// Copyright (c) Nicholas Fedor 2026 <nick@nickfedor.com>
// Copyright (c) Octávio Richter 2026
// SPDX-License-Identifier: AGPL-3.0-or-later

import QtQuick
import org.kde.plasma.workspace.dbus as DBus

// Follows the daemon's properties through PropertiesChanged. Plasma 6.3 lacks
// DBus.Properties, so this file fails to load there and Daemon reads the
// properties itself. Daemon sets service, path and iface when it creates this.
DBus.Properties {
    busType: DBus.BusType.Session
}
