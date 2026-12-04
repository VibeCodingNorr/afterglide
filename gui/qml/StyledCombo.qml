// SPDX-FileCopyrightText: 2026 VibeCodingNorr
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls.Basic
import "."

ComboBox {
    id: control
    implicitHeight: 38
    font.pixelSize: 14

    background: Rectangle {
        radius: 8
        color: control.hovered ? Theme.pillHover : Theme.pill
        border.color: control.activeFocus ? Theme.accent : Theme.border
    }
    contentItem: Text {
        leftPadding: 14
        rightPadding: control.indicator.width + 8
        text: control.displayText
        color: Theme.text
        font: control.font
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
    indicator: Icon {
        x: control.width - width - 12
        y: (control.height - height) / 2
        name: "expand_more"
        size: 20
        color: Theme.textDim
    }
    delegate: ItemDelegate {
        required property var modelData
        required property int index
        width: control.width
        height: 34
        highlighted: control.highlightedIndex === index
        contentItem: Text {
            text: modelData
            color: Theme.text
            font.pixelSize: 14
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            color: highlighted ? Theme.accentBg : "transparent"
            radius: 6
        }
    }
    popup: Popup {
        y: control.height + 4
        width: control.width
        implicitHeight: Math.min(contentItem.implicitHeight + 12, 300)
        padding: 6
        contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            model: control.popup.visible ? control.delegateModel : null
            currentIndex: control.highlightedIndex
        }
        background: Rectangle {
            radius: 10
            color: Theme.card
            border.color: Theme.border
        }
    }
}
