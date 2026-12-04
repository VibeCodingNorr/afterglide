// SPDX-FileCopyrightText: 2026 VibeCodingNorr
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import "."

// name: Material-Symbol (z. B. "home") oder "pkg/<paket>" für ein farbiges App-Symbol
Item {
    id: root
    property string name
    property int size: 18
    property color color: Theme.text
    readonly property string hex: color.toString().slice(1, 7)

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    Image {
        anchors.fill: parent
        source: root.name === "" ? "" : root.name.startsWith("pkg/") ? "image://icon/" + root.name
                                                                     : "image://icon/mat/" + root.name + "/" + root.hex
        sourceSize: Qt.size(root.size * 2, root.size * 2)
        smooth: true
        fillMode: Image.PreserveAspectFit
    }
}
