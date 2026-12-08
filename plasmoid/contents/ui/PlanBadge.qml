// Copyright (c) Nicholas Fedor 2026 <nick@nickfedor.com>
// Copyright (c) Octávio Richter 2026
// SPDX-License-Identifier: AGPL-3.0-or-later

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3

// A subscription plan, such as "Max 20x", in an outlined pill.
Rectangle {
    id: badge

    property string text

    implicitWidth: label.implicitWidth + Kirigami.Units.largeSpacing * 2
    implicitHeight: label.implicitHeight + 2
    radius: height / 2
    color: "transparent"
    border.width: 1
    border.color: Qt.alpha(Kirigami.Theme.textColor, 0.2)

    PlasmaComponents3.Label {
        id: label
        anchors.centerIn: parent
        text: badge.text
        textFormat: Text.PlainText
        font: Kirigami.Theme.smallFont
        color: Kirigami.Theme.disabledTextColor
    }
}
