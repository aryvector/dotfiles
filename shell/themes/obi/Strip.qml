import QtQuick
import qs.core
import "strip.js" as Print

// The title strip of a tiled window, 44 high: its name on the paper band, a border of vine between two rules, and a book, open while
// the window is in use. With the mouse on it three ribbons hang there, the buttons.
Item {
    id: root
    required property var t
    required property var c
    property bool active: false
    property bool lively: false    // a leaf may turn when it comes into use
    property string title
    property var buttons: []       // [sign, what it does], from left to right
    signal menu                    // a click on the title
    signal held(var event)         // the same with the right button
    readonly property int end: 156          // what the book takes
    readonly property int most: width - 84 - end - (width > 700 ? 110 : 8)      // for the letters of the title
    readonly property bool day: Look.light
    readonly property real named: band.visible ? band.x + band.width : 0
    // what theme.json has no name for: the vine, and the paper and ink of the book
    readonly property color vine: active ? day ? "#3a3936" : "#cfccc2" : day ? "#bdb9ac" : "#4a4945"
    readonly property color lines: day ? "#6e6a5e" : "#77746b"
    height: 44

    component Piece: Image {
        property var one           // of strip.js
        width: one?.w ?? 0; height: one?.h ?? 0
        source: one?.source ?? ""
        sourceSize: Qt.size(width, height)
    }

    Item {
        id: border
        visible: root.width >= 420 && width > 72
        x: Math.ceil(root.named) + 10; width: root.width - 176 - x; height: 44
        Rectangle { y: 10; width: parent.width; height: 2; color: root.active ? root.c.rule : root.day ? "#cfcbbf" : "#3d3c39" }
        Rectangle { y: 14; width: parent.width; height: 1; color: root.active ? root.c.rule : root.day ? "#cfcbbf" : "#3d3c39" }
        Rectangle { y: 38; width: parent.width; height: 1; color: root.active ? root.c.rule : root.day ? "#cfcbbf" : "#3d3c39" }
        Image { y: 11; width: parent.width; height: 30; source: Print.vine(String(root.vine), String(root.c.bg)).source; fillMode: Image.Tile; horizontalAlignment: Image.AlignLeft }
    }

    // The name.
    Piece {
        id: band
        visible: root.title !== "" && root.most > 40
        x: -9; y: 5
        one: Print.band(Math.ceil(name.width) + (root.active ? 84 : 58), root.active, ({ ghost: String(root.c.ghost), dots: String(root.c.dots), obi: root.t.dark.obi }))
        Serif {
            id: name
            t: root.t
            x: root.active ? 35 : 37; y: root.active ? 6 : 9
            width: Math.min(implicitWidth, root.most)
            text: root.title
            color: root.active ? root.t.dark.onObi : root.day ? root.c.muted : "#a9a69d"
            font { pixelSize: root.active ? 27 : 25; italic: !root.active; weight: root.active ? 550 : 500 }
        }
    }
    Reach { x: -9; width: root.width + 9 - (keys.visible ? root.end : 0); height: root.height; MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? root.held(event) : root.menu() } }

    // The book.
    Item {
        visible: keys.visible && !keys.hovered
        x: root.width - 152; y: 2; width: 148; height: 42
        Piece { visible: !root.active; one: Print.shut(root.day ? "#a9a597" : "#8a887f", root.day ? "#e2dfd4" : "#5d5c57", root.day ? "#c4c0b3" : "#33332f", root.day ? "#c4c0b3" : "#5a5954") }
        Piece { visible: root.active; one: Print.open(root.day ? "#ebe6d6" : String(root.c.fg), String(root.lines), String(root.c.bg)) }
        Piece {
            visible: root.active
            one: Print.leaf(root.t.dark.obi)
            transform: Scale { id: turned; origin.x: 74 }
        }
        NumberAnimation { id: turn; target: turned; property: "xScale"; from: -1; to: 1; duration: 420; easing.type: Easing.InOutQuad }
    }
    onActiveChanged: if (active && lively) turn.restart(); else turn.complete()

    // The ribbons.
    Repeater {
        model: keys.hovered ? root.buttons : []
        Piece {
            required property var modelData
            required property int index
            readonly property bool hot: places.itemAt(index)?.containsMouse ?? false
            x: root.width - 146 + 48 * index; y: 2
            one: hot ? Print.ribbon(modelData[0], root.t.dark.obi, "#4d6400", "#7a9900", root.t.dark.onObi, true)
                : Print.ribbon(modelData[0], String(root.c.fg), root.day ? "#4a4a4a" : "#a9a597", root.day ? "#4a4a4a" : "#c9c6bb", String(root.c.bg), false)
        }
    }
    Reach {
        id: keys
        visible: root.width > 200
        x: root.width - root.end; width: root.end; height: root.height
        Repeater {
            id: places
            model: root.buttons
            MouseArea { required property var modelData; required property int index; x: 5 + 48 * index; width: 48; height: 44; hoverEnabled: true; onClicked: modelData[1]() }
        }
    }
}
