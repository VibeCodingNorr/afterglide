// SPDX-FileCopyrightText: 2026 VibeCodingNorr
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import "."

Rectangle {
    property bool hovered: false
    color: hovered ? Theme.cardHover : Theme.card
    radius: Theme.radius
    border.color: Theme.border
    border.width: 1
    Behavior on color { ColorAnimation { duration: 120 } }
}
