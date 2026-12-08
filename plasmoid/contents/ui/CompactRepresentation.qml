// Copyright (c) Nicholas Fedor 2026 <nick@nickfedor.com>
// Copyright (c) Octávio Richter 2026
// SPDX-License-Identifier: AGPL-3.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

// Panel view: up to two rows such as "5h ▕bar▏ 66%" over "7d ▕bar▏ 17%". The
// font follows the panel thickness, and a vertical panel stacks percent over bar.
// In compact mode a panel shows only the percentages, one per provider, each in
// its provider's color.
MouseArea {
    id: compact

    required property UsageModel usage
    required property PlasmoidItem plasmoidItem
    property bool compactMode: false

    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    // On the desktop a small widget keeps its bars, which name the limits.
    readonly property bool numbersOnly: compactMode && (vertical || Plasmoid.formFactor === PlasmaCore.Types.Horizontal)
    readonly property var entries: numbersOnly ? usage.providerBars : usage.panelBars
    // Two rows share the height. A row may be a little shorter than the font's
    // line box, because glyphs never use the full box.
    readonly property real rowFit: 0.9
    readonly property bool defaultFits: height >= 2 * rowFit * defaultMetrics.height
    readonly property bool twoRows: height >= 2 * rowFit * smallMetrics.height
    readonly property int rowHeight: Math.floor(height / 2)
    readonly property font rowFont: defaultFits ? Kirigami.Theme.defaultFont : Kirigami.Theme.smallFont
    readonly property int barWidth: Math.round(Kirigami.Units.gridUnit * (defaultFits ? 4 : 3.5))
    // Both rows share the widest label's width so their bars line up. The cap
    // keeps a long limit name from crowding the panel, and such a name elides.
    readonly property int labelWidth: {
        const metrics = defaultFits ? defaultMetrics : smallMetrics;
        const widest = Math.max(...entries.map(b => metrics.advanceWidth(b.short)));
        return Math.min(Math.ceil(widest), Kirigami.Units.gridUnit * 4);
    }
    readonly property string summary: entries.map(b => b.short + " " + b.percentText).join(", ")

    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
    hoverEnabled: true
    opacity: usage.isStale ? 0.6 : 1

    Accessible.name: i18nc("usage title and panel summary", "%1: %2", usage.title, summary)
    Accessible.role: Accessible.Button

    Layout.minimumWidth: vertical ? -1 : layout.implicitWidth
    Layout.preferredWidth: vertical ? -1 : layout.implicitWidth
    Layout.minimumHeight: vertical ? layout.implicitHeight : -1
    Layout.preferredHeight: vertical ? layout.implicitHeight : -1

    onClicked: mouse => {
        if (mouse.button === Qt.MiddleButton) {
            usage.requestRefresh();
        } else {
            plasmoidItem.expanded = !plasmoidItem.expanded;
        }
    }

    FontMetrics {
        id: defaultMetrics
        font: Kirigami.Theme.defaultFont
    }
    FontMetrics {
        id: smallMetrics
        font: Kirigami.Theme.smallFont
    }
    TextMetrics {
        id: percentMetrics
        font: compact.rowFont
        text: "100%"
    }

    GridLayout {
        id: layout

        anchors.centerIn: compact.vertical ? undefined : parent
        anchors.left: compact.vertical ? parent.left : undefined
        anchors.right: compact.vertical ? parent.right : undefined
        anchors.verticalCenter: compact.vertical ? parent.verticalCenter : undefined
        anchors.margins: compact.vertical ? Kirigami.Units.smallSpacing : 0

        flow: compact.vertical || compact.twoRows ? GridLayout.TopToBottom : GridLayout.LeftToRight
        rowSpacing: compact.vertical ? Kirigami.Units.smallSpacing * 2 : 0
        columnSpacing: Kirigami.Units.largeSpacing

        // Keyed by count, so value changes never rebuild the delegates.
        Repeater {
            model: compact.entries.length

            delegate: Loader {
                id: entry
                required property int index
                readonly property var bar: compact.entries[index] ?? ({ short: "", percent: 0, percentText: "", level: 0, provider: "" })
                readonly property color accent: compact.usage.accent(bar.provider, Kirigami.Theme.highlightColor)
                Layout.fillWidth: compact.vertical
                Layout.preferredHeight: compact.twoRows && !compact.vertical ? compact.rowHeight : -1
                sourceComponent: compact.numbersOnly ? numberEntry : compact.vertical ? verticalEntry : horizontalEntry

                Component {
                    id: horizontalEntry
                    RowLayout {
                        spacing: Kirigami.Units.smallSpacing
                        PlasmaComponents3.Label {
                            Layout.preferredWidth: compact.labelWidth
                            text: entry.bar.short
                            font: compact.rowFont
                            color: Kirigami.Theme.disabledTextColor
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                        }
                        UsageBar {
                            Layout.preferredWidth: compact.barWidth
                            Layout.preferredHeight: Kirigami.Units.smallSpacing
                            Layout.alignment: Qt.AlignVCenter
                            percent: entry.bar.percent
                            level: entry.bar.level
                            accent: entry.accent
                        }
                        PlasmaComponents3.Label {
                            Layout.preferredWidth: Math.ceil(percentMetrics.advanceWidth)
                            horizontalAlignment: Text.AlignRight
                            text: entry.bar.percentText
                            font: compact.rowFont
                            textFormat: Text.PlainText
                            color: compact.levelColor(entry.bar.level)
                        }
                    }
                }

                Component {
                    id: verticalEntry
                    ColumnLayout {
                        spacing: Kirigami.Units.smallSpacing
                        PlasmaComponents3.Label {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            fontSizeMode: Text.HorizontalFit
                            minimumPixelSize: 6
                            text: entry.bar.percentText
                            font: Kirigami.Theme.smallFont
                            textFormat: Text.PlainText
                            color: compact.levelColor(entry.bar.level)
                        }
                        UsageBar {
                            Layout.fillWidth: true
                            Layout.preferredHeight: Kirigami.Units.smallSpacing
                            percent: entry.bar.percent
                            level: entry.bar.level
                            accent: entry.accent
                        }
                    }
                }

                // The color names the provider, since there is no label, so it
                // stays the same near a limit. The tooltip has the details.
                Component {
                    id: numberEntry
                    RowLayout {
                        spacing: 0
                        PlasmaComponents3.Label {
                            Layout.fillWidth: true
                            // Wide enough for "100%", so the panel never shifts.
                            Layout.preferredWidth: compact.vertical ? -1 : Math.ceil(percentMetrics.advanceWidth)
                            horizontalAlignment: compact.vertical ? Text.AlignHCenter : Text.AlignRight
                            fontSizeMode: compact.vertical ? Text.HorizontalFit : Text.FixedSize
                            minimumPixelSize: 6
                            text: entry.bar.percentText
                            font: compact.vertical ? Kirigami.Theme.smallFont : compact.rowFont
                            textFormat: Text.PlainText
                            color: entry.accent
                        }
                    }
                }
            }
        }
    }

    function levelColor(level: int): color {
        return level >= 2 ? Kirigami.Theme.negativeTextColor
             : level === 1 ? Kirigami.Theme.neutralTextColor
             : Kirigami.Theme.textColor;
    }
}
