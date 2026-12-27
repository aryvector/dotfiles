import QtQuick
import QtQuick.Effects
import qs.core
import qs.services

// A window in the switcher: its label as on the desktop, and on it the whole window. The one that is meant is yellow and lies higher.
Item {
    id: root
    required property var t
    required property var c
    required property var w
    required property var cell          // of lay.js
    property string letter
    property bool on: false
    property bool here: false          // the one we came from
    property bool capture: true
    readonly property string app: Apps.of(w).name.toLowerCase()
    readonly property string own: Apps.title(w)
    width: cell.cell; height: cell.h + 82

    RectangularShadow { anchors.fill: parent; offset.y: root.on ? 18 : 6; blur: root.on ? 40 : 16; color: root.on ? "#cc14183a" : "#6614183a" }
    Rectangle { anchors.fill: parent; color: root.on ? root.c.yellow : root.c.paper }
    Rectangle { x: 10; y: 10; width: parent.width - 20; height: 56; color: root.on ? root.c.yellow : root.c.idle }
    Row {
        x: 90; y: 10; height: 56; spacing: 12
        Big { id: name; t: root.t; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, key.x - 90 - 12); text: root.own || root.app; color: root.c.ink; font.pixelSize: 20 }
        Txt { t: root.t; anchors.verticalCenter: parent.verticalCenter; visible: !!root.own && key.x - 90 - name.width - 24 > implicitWidth; text: root.app; color: root.c.ink; font.pixelSize: 19 }
    }
    Rectangle {
        id: key
        x: parent.width - 20 - width; y: 20
        width: root.letter ? 36 : 0; height: 36
        color: root.c.ink
        Big { t: root.t; anchors.centerIn: parent; text: root.letter.toLowerCase(); color: root.c.paper; elide: Text.ElideNone; tight: 0; font.pixelSize: 20 }
    }
    Rectangle {
        x: root.cell.x - root.cell.left; y: 72
        width: root.cell.w; height: root.cell.h
        color: root.c.card
        clip: true
        WindowView { id: view; anchors.fill: parent; w: root.w; capture: root.capture }
        Emblem { visible: !view.hasContent; anchors.centerIn: parent; width: Math.min(160, 0.7 * parent.height); t: root.t; w: root.w }
    }
    Rectangle { visible: root.here && root.cell.w > 200; x: root.cell.x - root.cell.left; y: 72 + root.cell.h - 38; width: said.implicitWidth + 28; height: 38; color: root.c.orange; Txt { id: said; t: root.t; anchors.centerIn: parent; text: "you are here"; color: root.c.ink; font.pixelSize: 18 } }
    Emblem { t: root.t; w: root.w; x: -6; y: -14; width: 92; rotation: -7 }
}
