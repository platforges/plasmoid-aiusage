// Copyright (c) Nicholas Fedor 2026 <nick@nickfedor.com>
// Copyright (c) Octávio Richter 2026
// SPDX-License-Identifier: AGPL-3.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3

// One provider's part of the popup: its limits, or a notice when none can be
// trusted, then its status line. When the popup lists both providers, a
// heading names the provider and links its usage page.
ColumnLayout {
    id: part

    required property UsageModel usage
    // One of UsageModel.sections, or null.
    required property var section
    property bool showHeader: false

    readonly property var rows: section ? section.rows : []
    readonly property var emptyState: section ? section.emptyState : null

    spacing: Kirigami.Units.largeSpacing

    RowLayout {
        Layout.fillWidth: true
        visible: part.showHeader
        spacing: Kirigami.Units.largeSpacing

        Kirigami.Heading {
            level: 5
            text: part.section ? part.section.name : ""
            font.weight: Font.DemiBold
            textFormat: Text.PlainText
        }
        PlanBadge {
            visible: text !== "" && !part.emptyState
            text: part.section ? part.section.plan : ""
        }
        Item {
            Layout.fillWidth: true
        }
        PlasmaComponents3.ToolButton {
            icon.name: "internet-web-browser-symbolic"
            display: PlasmaComponents3.AbstractButton.IconOnly
            text: i18nc("@action:button %1 is Claude or Codex", "Open %1 usage page", part.section ? part.section.name : "")
            onClicked: Qt.openUrlExternally(part.section.usageUrl)
            PlasmaComponents3.ToolTip.text: text
            PlasmaComponents3.ToolTip.visible: hovered
        }
    }

    // Each row takes an equal share of any spare height, so rows spread out
    // evenly when the widget is resized taller than its content.
    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: !part.emptyState
        spacing: Kirigami.Units.largeSpacing

        // Keyed by count: delegates survive value changes and are only rebuilt
        // when rows are added or removed, never during a layout pass.
        Repeater {
            model: part.rows.length
            delegate: Item {
                id: slot
                required property int index
                readonly property var row: part.rows[index] ?? null
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: delegate.implicitHeight
                implicitHeight: delegate.implicitHeight

                BarDelegate {
                    id: delegate
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    opacity: part.section && part.section.dimBars ? 0.6 : 1
                    label: slot.row ? slot.row.label : ""
                    percent: slot.row ? slot.row.percent : 0
                    percentText: slot.row ? slot.row.percentText : ""
                    level: slot.row ? slot.row.level : 0
                    leftText: slot.row ? slot.row.leftText : ""
                    rightText: slot.row ? slot.row.rightText : ""
                    accent: part.usage.accent(slot.row ? slot.row.provider : "", Kirigami.Theme.highlightColor)
                }
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        // A listed provider's notice needs less room than the popup's only one.
        Layout.minimumHeight: Kirigami.Units.gridUnit * (part.showHeader ? 3 : 7)
        visible: !!part.emptyState
        spacing: Kirigami.Units.smallSpacing

        Item {
            Layout.fillHeight: true
        }
        PlasmaComponents3.Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: part.emptyState ? part.emptyState.title : ""
            textFormat: Text.PlainText
            font.weight: Font.DemiBold
            wrapMode: Text.Wrap
        }
        PlasmaComponents3.Label {
            Layout.fillWidth: true
            Layout.leftMargin: Kirigami.Units.gridUnit
            Layout.rightMargin: Kirigami.Units.gridUnit
            visible: text !== ""
            horizontalAlignment: Text.AlignHCenter
            text: part.emptyState ? part.emptyState.body : ""
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            font: Kirigami.Theme.smallFont
            color: Kirigami.Theme.disabledTextColor
        }
        PlasmaComponents3.Button {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: Kirigami.Units.smallSpacing
            visible: !!part.emptyState && part.emptyState.button !== ""
            text: part.emptyState ? part.emptyState.button : ""
            onClicked: part.usage.requestRefresh()
        }
        Item {
            Layout.fillHeight: true
        }
    }

    // A listed provider's status line stays close to its rows instead.
    Kirigami.Separator {
        Layout.fillWidth: true
        visible: !part.showHeader
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Kirigami.Units.smallSpacing * 1.5

        Rectangle {
            implicitWidth: 6
            implicitHeight: 6
            radius: 3
            color: {
                switch (part.section ? part.section.footerTone : "") {
                case "positive": return Kirigami.Theme.positiveTextColor;
                case "neutral": return Kirigami.Theme.neutralTextColor;
                case "negative": return Kirigami.Theme.negativeTextColor;
                }
                return Kirigami.Theme.disabledTextColor;
            }
        }
        PlasmaComponents3.Label {
            Layout.fillWidth: true
            text: part.section ? part.section.footerText : ""
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font: Kirigami.Theme.smallFont
            color: Kirigami.Theme.disabledTextColor
        }
        PlasmaComponents3.Label {
            visible: text !== ""
            text: part.section ? part.section.footerRight : ""
            textFormat: Text.PlainText
            font: Kirigami.Theme.smallFont
            color: Kirigami.Theme.disabledTextColor
        }
    }
}
