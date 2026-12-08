// Copyright (c) Nicholas Fedor 2026 <nick@nickfedor.com>
// Copyright (c) Octávio Richter 2026
// SPDX-License-Identifier: AGPL-3.0-or-later

import QtQuick
import org.kde.plasma.configuration

// The widget's settings pages. The daemon owns the General settings, so that
// page reads and writes them over D-Bus. The Appearance settings belong to
// this widget alone and live in the applet configuration, see main.xml.
ConfigModel {
    ConfigCategory {
        name: i18nc("@title:tab", "General")
        icon: "configure"
        source: "ConfigGeneral.qml"
    }
    ConfigCategory {
        name: i18nc("@title:tab", "Appearance")
        icon: "preferences-desktop-color"
        source: "ConfigAppearance.qml"
    }
}
