// SPDX-FileCopyrightText: 2026 VibeCodingNorr
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts
import "."

// Hinweis (Neustart, Fehler, .pacnew) mit farbigem Rand links
Card {
    id: root
    property string icon
    property string title
    property string text
    property string action: ""
    property color tone: Theme.accent
    property color toneBg: Theme.accentBg
    signal actionClicked()
    Layout.fillWidth: true
    implicitHeight: Math.max(64, row.implicitHeight + 24)

    Rectangle {
        width: 4
        radius: 2
        color: root.tone
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.margins: 10
    }
    RowLayout {
        id: row
        anchors.fill: parent
        anchors.leftMargin: 26
        anchors.rightMargin: 16
        spacing: 14
        Rectangle {
            implicitWidth: 36
            implicitHeight: 36
            radius: 9
            color: root.toneBg
            Icon { anchors.centerIn: parent; name: root.icon; size: 20; color: root.tone }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text { text: root.title; color: Theme.text; font.pixelSize: 14; font.weight: Font.DemiBold }
            Text {
                Layout.fillWidth: true
                text: root.text
                color: Theme.textDim
                font.pixelSize: 12
                wrapMode: Text.WordWrap
            }
        }
        PillButton {
            visible: root.action !== ""
            text: root.action
            onClicked: root.actionClicked()
        }
    }
}
