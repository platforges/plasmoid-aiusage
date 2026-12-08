// Copyright (c) Nicholas Fedor 2026 <nick@nickfedor.com>
// Copyright (c) Octávio Richter 2026
// SPDX-License-Identifier: AGPL-3.0-or-later

import QtQuick

// Stands in for DBus.Properties from Plasma 6.4 and later.
QtObject {
    property string service
    property string path
    property string iface
    // Assigning it emits propertiesChanged, as a PropertiesChanged signal does.
    property var properties: ({})
    property int updates: 0

    signal refreshed()

    function updateAll() {
        updates += 1;
    }
}
