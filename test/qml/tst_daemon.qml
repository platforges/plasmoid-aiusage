// Copyright (c) Nicholas Fedor 2026 <nick@nickfedor.com>
// Copyright (c) Octávio Richter 2026
// SPDX-License-Identifier: AGPL-3.0-or-later

import QtQuick
import QtTest
import "../../plasmoid/contents/ui"

// Covers how the widget reaches the daemon. The tests run on a private bus
// where no daemon runs, so every call fails, which is enough to check that each
// reply reaches its callback.
Item {
    id: root

    Component {
        id: daemonComponent
        Daemon {
            propertyName: "Snapshot"
        }
    }

    TestCase {
        name: "Daemon"

        function init() {
            failOnWarning(/TypeError|ReferenceError/);
        }

        function make(source) {
            const daemon = createTemporaryObject(daemonComponent, root, { followerSource: Qt.resolvedUrl(source) });
            verify(daemon !== null);
            return daemon;
        }

        function test_pollsWithoutDBusProperties() {
            const daemon = make("MissingProperties.qml");
            verify(daemon.polling);
            compare(daemon.follower, null);
        }

        // An unreferenced reply is collected before it finishes, and then its
        // callback never runs.
        function test_callReachesItsCallbackAfterCollection() {
            const daemon = make("MissingProperties.qml");
            let replied = false;
            let error = null;
            daemon.call("Refresh", [], () => { replied = true; }, reply => { error = reply.error.message; });
            gc();
            tryVerify(() => error !== null);
            verify(!replied);
            verify(error !== "");
        }

        function test_destroyedDaemonDropsItsReplies() {
            const daemon = make("MissingProperties.qml");
            let called = false;
            daemon.call("Refresh", [], () => { called = true; }, () => { called = true; });
            daemon.destroy();
            wait(500);
            verify(!called);
        }

        function test_failedReadsDoNotBlockLaterReads() {
            const daemon = make("MissingProperties.qml");
            daemon.update();
            daemon.update();
            tryVerify(() => !daemon.reading && daemon.pending.length === 0);
            compare(daemon.json, "");
        }

        function test_followsDBusProperties() {
            const daemon = make("FakeProperties.qml");
            verify(!daemon.polling);
            const follower = daemon.follower;
            verify(follower !== null);
            compare(follower.service, "io.github.platforges.AIUsage1");
            compare(follower.path, "/io/github/platforges/AIUsage1");
            compare(follower.iface, "io.github.platforges.AIUsage1");

            follower.properties = { Snapshot: "{\"v\":1}" };
            compare(daemon.json, "{\"v\":1}");

            follower.properties.Snapshot = "{\"v\":1,\"x\":2}";
            follower.refreshed();
            compare(daemon.json, "{\"v\":1,\"x\":2}");

            daemon.update();
            compare(follower.updates, 1);
        }

        function test_callsDoNotPollWhileFollowing() {
            const daemon = make("FakeProperties.qml");
            let error = null;
            daemon.call("Refresh", [], () => {}, reply => { error = reply.error.message; });
            tryVerify(() => error !== null);
            compare(daemon.fastReads, 0);
            verify(!daemon.poller.running);
        }
    }
}
