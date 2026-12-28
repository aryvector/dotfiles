import QtQuick
import qs.core
import "strip.js" as Town

// The title strip of a tiled window, a box 40 high: a card with the name, behind it the town at night, and a house at its end with
// three rooms, lit while the window is in use. With the mouse on it the rooms show the three buttons.
Item {
    id: root
    required property var t
    required property var c
    property bool active: false
    property int seed: 1
    property string title
    property string icon
    property var buttons: []       // [sign, what it does], from left to right
    signal menu                    // a click on the title
    signal held(var event)         // the same with the right button
    readonly property int end: 126          // what the house takes
    readonly property int most: width - 66 - end - (width > 700 ? 120 : 8)      // for the letters of the title
    height: 40

    component Pixels: Image {
        property var one           // of strip.js
        width: 2 * (one?.w ?? 0); height: 2 * (one?.h ?? 0)
        source: one?.source ?? ""
        sourceSize: Qt.size(one?.w ?? 0, one?.h ?? 0)
        smooth: false
    }
    Rectangle { anchors.fill: parent; color: root.c.bg; border { width: 2; color: root.active ? root.c.mid : root.c.line } }
    Image { x: 2; y: 2; width: root.width - 4; height: 36; source: Town.haze(root.active ? "#0e3042" : "#0a2029"); fillMode: Image.Tile; horizontalAlignment: Image.AlignLeft; verticalAlignment: Image.AlignTop; smooth: false }
    Pixels { visible: root.width >= 420; x: 2; y: 2; one: visible ? Town.town(Math.floor((root.width - 4) / 2), root.seed, root.active, root.c) : null }

    // The name.
    Rectangle { visible: root.active && card.visible; x: 4; y: 8; width: card.width; height: 36; color: root.c.shade }
    Pixels {
        id: card
        visible: root.title !== "" && root.most > 40
        y: 4
        one: Town.card(Math.ceil(name.width / 2) + 31, 18, root.active, root.active ? root.c.fg : root.c.line, root.active ? root.c.lit : root.c.bg, "#a5c3d1")
        Rectangle { x: 2; y: 2; width: 34; height: 32; color: root.active ? "#123f54" : "#081c26" }
        Rectangle { x: 36; y: 2; width: 2; height: 32; color: root.active ? root.c.fg : root.c.line }
        Sign { x: 2 + 2 * Math.floor((34 - width) / 4); y: 2 + 2 * Math.floor((32 - height) / 4); name: root.icon; ink: root.active ? root.c.fg : root.c.mid }
        Mono { id: name; t: root.t; x: 46; height: 36; verticalAlignment: Text.AlignVCenter; width: Math.min(implicitWidth, root.most); text: root.title; color: root.active ? root.c.litFg : root.c.muted }
    }
    Reach { width: root.width - (keys.visible ? root.end : 0); height: root.height; MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? root.held(event) : root.menu() } }

    // The house.
    Pixels { visible: keys.visible; x: root.width - 130; y: 2; one: Town.wall(root.active || keys.hovered, root.c) }
    Repeater {
        model: keys.visible ? 3 : 0
        Rectangle {
            id: room
            required property int index
            readonly property bool hot: keys.hovered && (places.itemAt(index)?.containsMouse ?? false)
            readonly property bool lit: root.active || keys.hovered
            x: root.width - 120 + 38 * index; y: 7; width: 36; height: 31
            color: hot ? root.c.fg : lit ? root.c.lit : "#1f4f66"
            Rectangle { x: -2; y: 29; width: 40; height: 2; color: room.lit ? root.c.mid : "#1f4f66" }
            Pixels { visible: !keys.hovered; x: 2; y: 2; one: root.active ? Town.room(room.index, root.c) : Town.blind(root.c) }
            Rectangle {
                visible: keys.hovered
                x: 2; y: 2; width: 32; height: 26
                color: room.hot ? root.c.fg : root.c.shade
                Rectangle { width: 32; height: 2; color: room.hot ? "#ffffff" : root.c.mid }
                Pixels { x: 8; y: 4; one: root.buttons[room.index] ? Town.sign(root.buttons[room.index][0], room.hot ? root.c.bg : root.c.fg) : null }
            }
        }
    }
    Reach {
        id: keys
        visible: root.width > 180
        x: root.width - root.end; width: root.end; height: root.height
        Repeater {
            id: places
            model: root.buttons
            MouseArea { required property var modelData; required property int index; x: 5 + 38 * index; width: 38; height: 40; hoverEnabled: true; onClicked: modelData[1]() }
        }
    }
}
