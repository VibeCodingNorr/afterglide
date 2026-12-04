// SPDX-FileCopyrightText: 2026 VibeCodingNorr
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts
import "."

ColumnLayout {
    property string title
    property string subtitle
    Layout.fillWidth: true
    spacing: 4
    Text {
        text: parent.title
        color: Theme.text
        font.pixelSize: 26
        font.weight: Font.Bold
    }
    Text {
        visible: parent.subtitle !== ""
        Layout.fillWidth: true
        text: parent.subtitle
        color: Theme.textDim
        font.pixelSize: 14
        wrapMode: Text.WordWrap
    }
}
