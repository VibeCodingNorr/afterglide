// SPDX-FileCopyrightText: 2026 VibeCodingNorr
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import "."

Rectangle {
    id: root
    property string text
    property bool check: false
    property color fg: Theme.accentBright
    property color bg: Theme.accentBg
    radius: 6
    color: bg
    implicitHeight: 20
    implicitWidth: label.implicitWidth + (check ? 26 : 14)
    Text {
        id: label
        anchors.verticalCenter: parent.verticalCenter
        x: root.check ? 20 : 7
        text: root.text
        color: root.fg
        font.pixelSize: 11
        font.weight: Font.Medium
    }
    Text {
        visible: root.check
        anchors.verticalCenter: parent.verticalCenter
        x: 7
        text: "✓"
        color: root.fg
        font.pixelSize: 11
        font.bold: true
    }
}
