// Copyright (c) Nicholas Fedor 2026 <nick@nickfedor.com>
// Copyright (c) Octávio Richter 2026
// SPDX-License-Identifier: AGPL-3.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root

    // The Appearance settings, from contents/config/main.xml.
    property UsageModel usage: UsageModel {
        claudeColor: Plasmoid.configuration.claudeColor
        codexColor: Plasmoid.configuration.codexColor
        showBothProviders: Plasmoid.configuration.showBothProviders
    }

    Plasmoid.icon: "speedometer"
    Plasmoid.backgroundHints: PlasmaCore.Types.DefaultBackground | PlasmaCore.Types.ConfigurableBackground
    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18nc("@action", "Refresh Now")
            icon.name: "view-refresh"
            onTriggered: root.usage.requestRefresh()
        },
        PlasmaCore.Action {
            text: i18nc("@action", "Open Usage Page")
            icon.name: "internet-web-browser-symbolic"
            onTriggered: Qt.openUrlExternally(root.usage.usageUrl)
        }
    ]

    // Small desktop placements fall back to the compact view.
    switchWidth: Kirigami.Units.gridUnit * 12
    switchHeight: Kirigami.Units.gridUnit * 8

    toolTipMainText: usage.title
    toolTipSubText: usage.tooltipText
    toolTipTextFormat: Text.PlainText

    // Deferred so the popup finishes its first layout before data changes.
    onExpandedChanged: () => {
        if (root.expanded) {
            Qt.callLater(root.usage.refreshIfAllowed);
        }
    }

    compactRepresentation: CompactRepresentation {
        usage: root.usage
        plasmoidItem: root
        compactMode: Plasmoid.configuration.compactMode
    }

    fullRepresentation: FullRepresentation {
        usage: root.usage
    }
}
