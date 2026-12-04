// SPDX-FileCopyrightText: 2026 VibeCodingNorr
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts
import "."

Rectangle {
    id: root
    property string icon
    property string text
    property bool active: false
    property int badge: 0
    signal clicked()

    Layout.fillWidth: true
    implicitHeight: 42
    radius: 8
    color: active ? Theme.accentBg : (mouse.containsMouse ? Theme.navHover : "transparent")

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 10
        spacing: 14
        Icon { name: root.icon; size: 20; color: root.active ? Theme.text : Theme.textDim }
        Text {
            Layout.fillWidth: true
            text: root.text
            color: root.active ? Theme.text : Theme.textDim
            font.pixelSize: 14
            font.weight: root.active ? Font.DemiBold : Font.Normal
        }
        Rectangle {
            visible: root.badge > 0
            radius: height / 2
            color: Theme.accent
            implicitHeight: 20
            implicitWidth: Math.max(20, badgeText.implicitWidth + 12)
            Text {
                id: badgeText
                anchors.centerIn: parent
                text: root.badge
                color: Theme.accentInk
                font.pixelSize: 11
                font.bold: true
            }
        }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
