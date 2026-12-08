// Copyright (c) Nicholas Fedor 2026 <nick@nickfedor.com>
// Copyright (c) Octávio Richter 2026
// SPDX-License-Identifier: AGPL-3.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import org.kde.plasma.workspace.dbus as DBus

// The plasmoid-aiusage daemon on the session bus: whether it runs, the latest
// value of one of its properties, and calls to its methods.
//
// On Plasma 6.4 and later the property follows PropertiesChanged, so nothing
// polls. Plasma 6.3 cannot receive D-Bus signals in QML, so there the property
// is read with Properties.Get while the daemon runs: every pollInterval, and
// every second for ten seconds after a call, because calls change the
// properties soon after they return.
//
// Either way the first read happens at startup, which also starts the daemon
// through D-Bus activation.
QtObject {
    id: daemon

    readonly property string busName: "io.github.platforges.AIUsage1"
    readonly property string objectPath: "/io/github/platforges/AIUsage1"

    // The property to follow: "Snapshot" or "Settings".
    required property string propertyName

    // The property's latest JSON, or "" before the first read.
    property string json: ""

    readonly property bool running: watcher.registered

    // True on Plasma 6.3, where the property is read on a timer.
    property bool polling: false

    // How often Plasma 6.3 reads the property while the daemon runs.
    property int pollInterval: 5000

    // The file that follows PropertiesChanged. Tests point it at a stand-in.
    property url followerSource: Qt.resolvedUrl("DaemonProperties.qml")

    // The object made from followerSource, or null when polling.
    property var follower: null

    property int fastReads: 0
    property bool reading: false
    property bool readAgain: false

    // Calls in flight, each { reply, handler }. The plugin hands every reply to
    // the JavaScript engine, which collects an unreferenced reply before it
    // finishes, and then its handler never runs.
    property var pending: []

    // Calls a method of the daemon's interface. onReply or onError receives
    // the DBusPendingReply. A call to a stopped daemon starts it.
    function call(member: string, args: var, onReply: var, onError: var) {
        send(busName, member, "", args, reply => {
            if (reply.isError) {
                onError(reply);
            } else {
                onReply(reply);
            }
            if (polling) {
                fastReads = 10;
                read();
            }
        });
    }

    // Reads the property again now.
    function update() {
        if (follower) {
            follower.updateAll();
        } else {
            read();
        }
    }

    function send(iface: string, member: string, signature: string, args: var, done: var) {
        const message = { service: busName, path: objectPath, iface: iface, member: member, arguments: args };
        // The signature covers the whole argument list, such as "(ss)". Without
        // one the plugin asks Introspect for it first.
        if (signature !== "") {
            message.signature = signature;
        }
        // Plasma 6.3 has only this one-argument form. It ignores the callbacks
        // that later versions also accept.
        const reply = DBus.SessionBus.asyncCall(message);
        const entry = { reply: reply, handler: null };
        entry.handler = () => {
            pending.splice(pending.indexOf(entry), 1);
            done(reply);
        };
        reply.finished.connect(entry.handler);
        pending.push(entry);
    }

    // One Get at a time, so an older reply never overwrites a newer one.
    function read() {
        if (reading) {
            readAgain = true;
            return;
        }
        reading = true;
        send("org.freedesktop.DBus.Properties", "Get", "(ss)", [busName, propertyName], reply => {
            reading = false;
            if (reply.isError) {
                console.warn("plasmoid-aiusage: reading", propertyName, "failed:", reply.error.message);
            } else {
                // Get delivers a wrapped string.
                json = reply.value === undefined || reply.value === null ? "" : String(reply.value);
            }
            if (readAgain) {
                readAgain = false;
                read();
            }
        });
    }

    function readFollower() {
        const raw = follower.properties[propertyName];
        // GetAll delivers a wrapped string and PropertiesChanged a plain one.
        json = raw === undefined || raw === null ? "" : String(raw);
    }

    Component.onCompleted: {
        const component = Qt.createComponent(followerSource);
        if (component.status === Component.Ready) {
            follower = component.createObject(daemon, { service: busName, path: objectPath, iface: busName });
        }
        if (follower) {
            follower.propertiesChanged.connect(readFollower);
            follower.refreshed.connect(readFollower);
            return;
        }
        console.info("plasmoid-aiusage: reading", propertyName, "every", pollInterval / 1000,
                     "s because DBus.Properties is unavailable:", component.errorString().trim());
        polling = true;
        read();
    }

    // A reply can finish after this object is gone, such as when the settings
    // dialog closes during a call.
    Component.onDestruction: {
        for (const entry of pending) {
            entry.reply.finished.disconnect(entry.handler);
        }
        pending = [];
    }

    // A restarted daemon emits nothing for a value it already had, so read
    // the property whenever the daemon appears.
    readonly property DBus.DBusServiceWatcher watcher: DBus.DBusServiceWatcher {
        busType: DBus.BusType.Session
        watchedService: daemon.busName
        onRegisteredChanged: {
            if (registered) {
                daemon.update();
            }
        }
    }

    readonly property Timer poller: Timer {
        interval: daemon.fastReads > 0 ? 1000 : daemon.pollInterval
        repeat: true
        running: daemon.polling && daemon.running
        onTriggered: {
            if (daemon.fastReads > 0) {
                daemon.fastReads -= 1;
            }
            daemon.read();
        }
    }
}
