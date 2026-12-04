// SPDX-FileCopyrightText: 2026 VibeCodingNorr
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts
import "."

RowLayout {
    id: root
    property string title
    property string action: ""
    signal actionClicked()
    Layout.fillWidth: true
    Layout.topMargin: 10
    Text {
        Layout.fillWidth: true
        text: root.title
        color: Theme.text
        font.pixelSize: 20
        font.weight: Font.Bold
    }
    PillButton {
        visible: root.action !== ""
        text: root.action
        implicitHeight: 28
        onClicked: root.actionClicked()
    }
}
