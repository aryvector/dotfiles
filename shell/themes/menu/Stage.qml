import QtQuick
import QtQuick.Effects

// The room above a single row: a leaning field with the chosen window whole and large, on a dim blur of itself.
// It draws the member's own capture again, so it costs no second one and is never behind it.
Slant {
    id: root
    required property var t
    required property var box       // its place, from ranks.js
    required property real unit
    property Item member: null
    property real entry: 1          // 0 to 1 while the screen comes in: it opens from left to right

    readonly property var c: t.dark
    readonly property bool pictured: member?.view.hasContent ?? false
    readonly property real wide: box.w - lean * box.h
    readonly property real shape: member?.cell.pw ? member.cell.pw / member.cell.ph : 1
    readonly property real tall: member?.cell.pw ? Math.min(box.h - 32, member.cell.full, (wide - 420) / shape) : Math.min(box.h - 120, 520)

    x: box.x + lean * box.h / 2
    y: box.y
    width: entry * wide
    height: box.h

    Item {
        anchors.fill: parent
        clip: true
        Rectangle { anchors.fill: parent; color: root.c.card }
        Slant {
            lean: -root.lean
            width: root.wide
            height: root.height

            Image {
                visible: !root.pictured
                x: -root.lean * parent.height / 2
                width: root.box.w
                height: parent.height
                fillMode: Image.Tile
                source: `data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' width='16' height='16'><circle cx='8' cy='8' r='2.5' fill='%23${String(root.c.line).slice(1)}'/></svg>`
            }

            // Blurred at one eighth of the size, which costs a sixty-fourth.
            MultiEffect {
                id: fog
                readonly property real cover: 1.1 / 8 * Math.max(root.box.w / root.shape, root.box.h)
                visible: root.pictured
                source: root.pictured ? root.member.view : null
                anchors.centerIn: parent
                width: cover * root.shape
                height: cover
                scale: 8
                autoPaddingEnabled: false
                blurEnabled: root.pictured
                blur: 1
                blurMax: 32
                saturation: 0.3
            }
            Rectangle { visible: root.pictured; x: -root.lean * parent.height / 2; width: root.box.w; height: parent.height; color: "black"; opacity: 0.68 }

            Rectangle { visible: root.pictured; anchors { fill: picture; margins: -2 } color: root.c.fg }
            ShaderEffectSource {
                id: picture
                visible: root.pictured
                sourceItem: root.pictured ? root.member.view : null
                x: root.lean * height / 2 + 22
                anchors.verticalCenter: parent.verticalCenter
                width: root.shape * root.tall
                height: root.tall
                textureSize: Qt.size(Math.round(width * root.unit), Math.round(height * root.unit))
            }
            Emblem {
                visible: !root.pictured
                t: root.t
                w: root.member?.w ?? null
                anchors.fill: picture
            }
            Caption {
                t: root.t
                w: root.member?.w ?? null
                index: root.member?.index ?? 0
                entry: root.entry
                x: picture.x + picture.width + 48
                y: Math.max(40, picture.y)
                width: root.wide - 0.12 * root.lean * root.height - x - 30
                room: root.height - y - 40
            }
        }
    }
    Rectangle { anchors { fill: parent; margins: -5 } color: "transparent"; antialiasing: true; border { width: 10; color: root.c.acc } }
}
