// Copyright (c) Nicholas Fedor 2026 <nick@nickfedor.com>
// Copyright (c) Octávio Richter 2026
// SPDX-License-Identifier: AGPL-3.0-or-later

import QtQuick
import org.kde.kirigami as Kirigami

// A rounded track with a fill colored by level: accent, warning or critical.
Item {
    id: bar

    property real percent: 0
    property int level: 0
    // The fill below the warning level, such as a provider's own color.
    property color accent: Kirigami.Theme.highlightColor

    implicitWidth: Kirigami.Units.gridUnit * 4
    implicitHeight: Kirigami.Units.largeSpacing

    readonly property real fraction: Math.max(0, Math.min(1, percent / 100))

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Kirigami.ColorUtils.linearInterpolation(Kirigami.Theme.backgroundColor, Kirigami.Theme.textColor, 0.1)
    }

    Rectangle {
        height: parent.height
        width: parent.width * bar.fraction
        visible: width > 0
        radius: height / 2
        color: bar.level >= 2 ? Kirigami.Theme.negativeTextColor
             : bar.level === 1 ? Kirigami.Theme.neutralTextColor
             : bar.accent
    }
}
