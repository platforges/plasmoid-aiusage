// Copyright (c) Nicholas Fedor 2026 <nick@nickfedor.com>
// Copyright (c) Octávio Richter 2026
// SPDX-License-Identifier: AGPL-3.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.kquickcontrols as KQuickControls

// Appearance page. These settings belong to the widget, not the daemon, so
// Plasma's configuration dialog loads and saves the cfg_ properties itself.
KCM.SimpleKCM {
    id: page

    property string cfg_claudeColor
    property string cfg_codexColor
    property alias cfg_showBothProviders: bothBox.checked
    property alias cfg_compactMode: compactBox.checked

    // A bar color as a hex value, or "" for the theme's accent color: a
    // picker, the hex text, and a button back to the theme's color.
    component ColorField: ColumnLayout {
        id: field

        // The saved value: "#rrggbb", or "" for the theme's color.
        property string value
        property string providerName

        // A new value to save, valid or "".
        signal picked(string hex)

        readonly property bool typedValid: hexField.text === "" || hexValue(hexField.text) !== ""

        // "#d97757" or "d97757" gives "#d97757". Anything else gives "", so
        // a value saves only once all six digits are typed. The widget reads
        // colors with the same rule, see UsageModel.accent.
        function hexValue(text: string): string {
            const hex = text.trim().startsWith("#") ? text.trim() : "#" + text.trim();
            return /^#[0-9a-f]{6}$/i.test(hex) ? hex : "";
        }

        spacing: Kirigami.Units.smallSpacing

        RowLayout {
            spacing: Kirigami.Units.smallSpacing

            KQuickControls.ColorButton {
                showAlphaChannel: false
                dialogTitle: i18nc("@title:window", "Choose %1 Bar Color", field.providerName)
                color: field.hexValue(field.value) !== "" ? field.value : Kirigami.Theme.highlightColor
                onAccepted: chosen => field.picked(chosen.toString())
            }
            QQC2.TextField {
                id: hexField
                Layout.preferredWidth: Kirigami.Units.gridUnit * 6
                text: field.value
                placeholderText: i18nc("color field left empty", "Theme color")
                maximumLength: 7
                inputMethodHints: Qt.ImhNoPredictiveText
                Accessible.name: i18nc("@label", "%1 bar color", field.providerName)
                // A partial value saves nothing, so typing never jumps.
                onTextEdited: {
                    if (text.trim() === "") {
                        field.picked("");
                    } else if (field.hexValue(text) !== "") {
                        field.picked(field.hexValue(text));
                    }
                }
            }
            QQC2.ToolButton {
                icon.name: "edit-clear"
                display: QQC2.AbstractButton.IconOnly
                text: i18nc("@action:button", "Use the theme's color")
                enabled: field.value !== "" || hexField.text !== ""
                onClicked: {
                    hexField.clear();
                    field.picked("");
                }
                QQC2.ToolTip.text: text
                QQC2.ToolTip.visible: hovered
                QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
            }
        }
        QQC2.Label {
            visible: !field.typedValid
            text: i18n("Enter a hex color such as #d97757.")
            color: Kirigami.Theme.negativeTextColor
            font: Kirigami.Theme.smallFont
        }
    }

    Kirigami.FormLayout {
        ColorField {
            Kirigami.FormData.label: i18n("Claude bar color:")
            providerName: i18n("Claude")
            value: page.cfg_claudeColor
            onPicked: hex => page.cfg_claudeColor = hex
        }
        ColorField {
            Kirigami.FormData.label: i18n("Codex bar color:")
            providerName: i18n("Codex")
            value: page.cfg_codexColor
            onPicked: hex => page.cfg_codexColor = hex
        }
        QQC2.Label {
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            wrapMode: Text.Wrap
            font: Kirigami.Theme.smallFont
            color: Kirigami.Theme.disabledTextColor
            text: i18n("An empty color follows the theme's accent color. Bars near a limit still turn to the theme's warning colors.")
        }

        Item {
            Kirigami.FormData.isSection: true
        }

        QQC2.CheckBox {
            id: bothBox
            Kirigami.FormData.label: i18n("Popup:")
            text: i18n("Show Claude and Codex together")
        }
        QQC2.Label {
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            wrapMode: Text.Wrap
            font: Kirigami.Theme.smallFont
            color: Kirigami.Theme.disabledTextColor
            text: i18n("Lists both providers' limits at once instead of switching between them with buttons. Applies while Codex usage is on in the General page.")
        }

        QQC2.CheckBox {
            id: compactBox
            Kirigami.FormData.label: i18n("Panel:")
            text: i18n("Compact mode")
        }
        QQC2.Label {
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            wrapMode: Text.Wrap
            font: Kirigami.Theme.smallFont
            color: Kirigami.Theme.disabledTextColor
            text: i18n("In a panel, shows only one percentage for Claude and one for Codex, each in its bar color.")
        }
    }
}
