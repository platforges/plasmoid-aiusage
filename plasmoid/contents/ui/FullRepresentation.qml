// Copyright (c) Nicholas Fedor 2026 <nick@nickfedor.com>
// Copyright (c) Octávio Richter 2026
// SPDX-License-Identifier: AGPL-3.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3

// The full view in the popup and on the desktop. Plasma draws the outer frame.
Item {
    id: full

    required property UsageModel usage

    readonly property real sidePadding: Kirigami.Units.largeSpacing
    readonly property real verticalPadding: Kirigami.Units.smallSpacing

    implicitWidth: content.implicitWidth + sidePadding * 2
    implicitHeight: content.implicitHeight + verticalPadding * 2
    Layout.preferredWidth: Kirigami.Units.gridUnit * 22 + sidePadding * 2
    Layout.minimumWidth: Kirigami.Units.gridUnit * 16 + sidePadding * 2
    Layout.minimumHeight: implicitHeight
    Layout.preferredHeight: implicitHeight

    ColumnLayout {
        id: content

        anchors.fill: parent
        anchors.leftMargin: full.sidePadding
        anchors.rightMargin: full.sidePadding
        anchors.topMargin: full.verticalPadding
        anchors.bottomMargin: full.verticalPadding
        spacing: Kirigami.Units.largeSpacing

        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.largeSpacing

            RowLayout {
                visible: full.usage.codexSnapshot !== null && !full.usage.showingBoth
                spacing: Kirigami.Units.smallSpacing

                PlasmaComponents3.Button {
                    text: i18n("Claude")
                    checkable: true
                    autoExclusive: true
                    checked: !full.usage.showingCodex
                    onClicked: full.usage.selectedProvider = "claude"
                }
                PlasmaComponents3.Button {
                    text: i18n("Codex")
                    checkable: true
                    autoExclusive: true
                    checked: full.usage.showingCodex
                    onClicked: full.usage.selectedProvider = "codex"
                }
            }
            Kirigami.Heading {
                visible: full.usage.codexSnapshot === null || full.usage.showingBoth
                level: 4
                text: full.usage.title
                font.weight: Font.DemiBold
                textFormat: Text.PlainText
            }
            // With both providers listed, each section shows its own plan.
            PlanBadge {
                visible: !full.usage.showingBoth && full.usage.plan !== "" && !full.usage.emptyState
                text: full.usage.plan
            }
            Item {
                Layout.fillWidth: true
            }
            PlasmaComponents3.ToolButton {
                icon.name: "view-refresh"
                display: PlasmaComponents3.AbstractButton.IconOnly
                text: i18nc("@action:button", "Refresh")
                onClicked: full.usage.requestRefresh()
                PlasmaComponents3.ToolTip.text: text
                PlasmaComponents3.ToolTip.visible: hovered
            }
            PlasmaComponents3.ToolButton {
                visible: !full.usage.showingBoth
                icon.name: "internet-web-browser-symbolic"
                display: PlasmaComponents3.AbstractButton.IconOnly
                text: i18nc("@action:button", "Open usage page")
                onClicked: Qt.openUrlExternally(full.usage.usageUrl)
                PlasmaComponents3.ToolTip.text: text
                PlasmaComponents3.ToolTip.visible: hovered
            }
        }

        Kirigami.Separator {
            Layout.fillWidth: true
        }

        // Keyed by count, so the sections are only rebuilt when the popup
        // switches between one provider and both.
        Repeater {
            model: full.usage.sections.length
            delegate: ColumnLayout {
                id: slot
                required property int index
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Kirigami.Units.largeSpacing

                Kirigami.Separator {
                    Layout.fillWidth: true
                    visible: slot.index > 0
                }
                ProviderSection {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    usage: full.usage
                    section: full.usage.sections[slot.index] ?? null
                    showHeader: full.usage.showingBoth
                }
            }
        }
    }
}
