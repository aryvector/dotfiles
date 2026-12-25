import QtQuick

// The strip a window wears: its number, the app, the title, and the grey wedge, lit when the window has the focus. A
// floating one has a broken wedge. Notifications, prompts and lists wear it too. Drawn at true size, 32 high.
Item {
    id: root
    property var t
    property var c
    property bool light: false
    property bool on: false
    property bool floating: false
    property string mark                    // the number, or a sign
    property color markGround: on ? "#0a0a08" : c.tile
    property color markInk: on ? c.acc : c.stripText
    property string name
    property string title
    property string note                    // at the right end
    property string key
    property int seed: 300                 // which part of the tape it is on
    readonly property color ground: on ? c.slab : c.strip
    readonly property color ink: on ? c.onSlab : c.stripText
    readonly property var steps: on ? t.wedge[light ? "light" : "dark"].slice(1) : t.rest[light ? "light" : "dark"]
    height: 32
    clip: true

    Rectangle { anchors.fill: parent; color: root.steps[6] }
    Row {
        id: words
        z: 1
        height: parent.height
        Rectangle {
            width: Math.max(34, number.implicitWidth + 18); height: parent.height
            color: root.markGround
            border { width: root.on ? 2 : 0; color: root.c.slab }
            Anton { id: number; t: root.t; anchors.centerIn: parent; text: root.mark; color: root.markInk; font.pixelSize: 0.7 * root.height }
        }
        Rectangle {
            visible: root.name
            width: app.width + 26; height: parent.height
            color: root.ground
            Anton {
                id: app
                t: root.t
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, Math.max(0, root.width - 90))
                text: root.name
                color: root.ink
                font { pixelSize: 0.7 * root.height; capitalization: Font.AllUppercase; letterSpacing: 1.5 }
            }
        }
        Rectangle {
            readonly property real room: root.width - x - (root.note ? right.width + 24 : 0) - (root.key ? 40 : 0) - 60
            visible: root.title && room > 70
            width: Math.min(title.implicitWidth, room) + 16; height: parent.height
            color: root.ground
            Mono { id: title; t: root.t; width: parent.width - 16; height: parent.height; text: root.title; color: root.on ? root.ink : root.c.stripSub; font { pixelSize: 15; bold: true } }
        }
    }
    Row {
        id: wedge
        anchors { left: words.right; right: parent.right }
        height: parent.height
        Repeater {
            model: 7
            Rectangle {
                required property int index
                width: Math.ceil(wedge.width / 7); height: wedge.height
                color: root.steps[index]
            }
        }
    }
    // Dropouts, on the steps and never on a letter.
    Item {
        anchors.fill: wedge
        anchors.rightMargin: wedge.width * 2 / 7
        clip: true
        Image {
            x: -(root.seed % 1024); y: -(root.seed * 4 % 224)
            width: parent.width - x; height: 256
            source: root.t.dir + "art/drop.png"
            fillMode: Image.Tile
            horizontalAlignment: Image.AlignLeft; verticalAlignment: Image.AlignTop
            opacity: root.light && !root.on ? 0.4 : 1
        }
    }
    Hatch { visible: root.floating; anchors.fill: wedge; thick: root.on ? 5 : 2; ink: root.on ? "#0a0b09" : root.c.edge }
    Rectangle {
        visible: root.note
        anchors.right: parent.right
        width: right.width + 20; height: parent.height
        color: root.floating ? root.on ? root.c.slab : root.steps[6] : "transparent"
        Mono { id: right; t: root.t; anchors.centerIn: parent; text: root.note; font { pixelSize: 14; bold: root.floating && root.on } color: root.floating && root.on ? root.c.onSlab : root.on ? root.light ? "#151712" : "#a9b19f" : root.c.stripSub }
    }
    Scan { anchors.fill: parent; z: 2; strength: root.light && !root.on ? 0.1 : 0.3 }
    Rectangle {
        visible: root.key
        z: 3
        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
        width: letter.implicitWidth + 14; height: 24
        color: root.c.card
        border { width: 2; color: root.on ? root.c.slab : root.c.muted }
        Mono { id: letter; t: root.t; anchors.centerIn: parent; text: root.key; color: root.on ? root.c.fg : root.c.muted; font { pixelSize: 16; bold: true } }
    }
}
