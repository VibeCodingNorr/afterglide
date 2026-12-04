// SPDX-FileCopyrightText: 2026 VibeCodingNorr
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import "."

// Abgerundeter Knopf; style: "pill" (grau), "primary" (türkis), "light" (weiß, im Banner), "glass" (im Banner)
Rectangle {
    id: root
    property string text
    property string icon: ""
    property string style: "pill"
    signal clicked()

    readonly property bool dark: style === "primary" || style === "light"
    implicitHeight: 34
    implicitWidth: row.implicitWidth + 30
    radius: height / 2
    opacity: enabled ? 1 : 0.45
    color: {
        const h = mouse.containsMouse && enabled
        switch (style) {
        case "primary": return h ? Theme.accentBright : Theme.accent
        case "light":   return h ? "#ffffff" : "#eafffb"
        case "glass":   return Qt.rgba(1, 1, 1, h ? 0.24 : 0.15)
        default:        return h ? Theme.pillHover : Theme.pill
        }
    }
    Behavior on color { ColorAnimation { duration: 100 } }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8
        Icon {
            visible: root.icon !== ""
            color: root.dark ? Theme.accentInk : Theme.text
            name: root.icon
            size: 16
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            text: root.text
            color: root.dark ? Theme.accentInk : Theme.text
            font.pixelSize: 13
            font.weight: Font.DemiBold
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
