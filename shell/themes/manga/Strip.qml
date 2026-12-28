import QtQuick
import QtQuick.Shapes
import qs.core
import "strip.js" as Pieces

// The strip above a window. In use its name is said in a balloon, lines of speed run into the spot colour and the sound is DON; asleep it
// whispers, and the sound is that of silence. Under the mouse the sound turns into three panels: float, full, close.
Item {
    id: root
    required property var s
    property bool active: false
    property string title
    property var buttons: []          // what a click on each panel does
    signal chosen                     // the name was clicked
    signal asked                      // with the right button
    readonly property color ink: s.black
    readonly property color paper: s.sheet
    readonly property color night: Look.light ? s.card : s.black
    readonly property color line: Look.light ? s.rest : "#6d6b66"
    readonly property int sound: active ? 170 : 128

    height: 44

    component Line: Shape {
        property alias path: svg.path
        property alias fill: one.fillColor
        property alias ink: one.strokeColor
        property alias thick: one.strokeWidth
        property alias dashes: one.strokeStyle
        preferredRendererType: Shape.CurveRenderer
        ShapePath { id: one; fillColor: "transparent"; strokeColor: "transparent"; strokeWidth: -1; dashPattern: [3, 2.5]; joinStyle: ShapePath.RoundJoin; capStyle: ShapePath.FlatCap; PathSvg { id: svg } }
    }

    // Only where there is room for more than the name and the sound.
    Item {
        id: edge
        readonly property real rest: Math.max(0, width - 420)      // left of the piece that is always the same
        visible: root.width - label.width > 260
        x: label.width - 14
        width: root.width - x - root.sound; height: 44
        clip: width < 420
        Rectangle { visible: !root.active; y: 14; width: parent.width; height: 30; color: root.night }
        Item {
            visible: !root.active
            y: 14; width: parent.width; height: 30
            clip: true
            Image { anchors.right: parent.right; width: 1000; height: 30; sourceSize: Qt.size(width, height); source: root.active ? "" : Pieces.dusk(Look.light ? "#b9b5a8" : "#5a5954") }
        }
        Rectangle { visible: !root.active; y: 13; width: parent.width; height: 2; color: root.line }

        Line { visible: root.active; path: `M0 8L${edge.rest} 4.5V44H0Z`; fill: root.paper }
        Image { visible: root.active; x: parent.width - 420; width: 420; height: 44; sourceSize: Qt.size(width, height); source: root.active ? Pieces.burst(root.s.sheet, root.s.acc) : "" }
        Shape {
            visible: root.active
            y: 44
            preferredRendererType: Shape.CurveRenderer
            ShapePath { scale: Qt.size(edge.width / 1000, 1); fillColor: root.ink; strokeColor: "transparent"; strokeWidth: -1; PathSvg { path: Pieces.RAYS } }
        }
        Line { visible: root.active; path: `M0 8L${edge.rest} 4.5L${edge.width} 2`; ink: root.ink; thick: 3 }
    }

    // The name.
    Item {
        id: label
        readonly property real round: width - (root.active ? 6 : 0)      // the balloon without its shadow
        width: name.width + (root.active ? 58 : 46); height: 44
        Line { visible: root.active; x: 6; y: 48; path: Pieces.balloon(label.round, -41, -5); fill: root.s.acc }
        Line { visible: root.active; y: 44; path: Pieces.balloon(label.round, -41, -5); fill: root.paper; ink: root.ink; thick: 3.2 }
        Line { visible: root.active; y: 44; path: `M${label.round - 26} -9C${label.round - 12} -10 ${label.round - 6} -15 ${label.round - 4.5} -21`; ink: root.ink; thick: 1.4 }
        Line { visible: !root.active; y: 44; path: Pieces.balloon(label.round, -36, -6); fill: root.night; ink: Look.light ? root.s.muted : "#a9a69d"; thick: 2; dashes: ShapePath.DashLine }
        Text {
            id: name
            x: root.active ? 25 : 23
            anchors { baseline: parent.bottom; baselineOffset: root.active ? -13.5 : -13 }
            // A wide window keeps a piece of the lines, in a small one the name goes first.
            width: Math.max(0, Math.min(implicitWidth, root.width - root.sound - (root.width < 900 ? 64 : 290)))
            text: root.title
            textFormat: Text.PlainText
            elide: Text.ElideRight
            maximumLineCount: 1
            color: root.active ? root.ink : Look.light ? root.s.hush : "#c9c6bd"
            font { family: root.s.hand; pixelSize: root.active ? 27 : 23 }
        }
        Reach { anchors.fill: parent; MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? root.asked() : root.chosen() } }
    }

    // The sound.
    Item {
        id: end
        property int hot: -1
        x: root.width - 170; width: 172; height: 44
        Image { visible: root.active && !reach.hovered; anchors.fill: parent; sourceSize: Qt.size(width, height); source: root.active ? Pieces.don(root.s.sheet, root.s.black, root.s.acc) : "" }
        Rectangle {
            visible: !root.active && !reach.hovered
            x: 42; y: 14; width: 128; height: 30
            color: root.night
            Rectangle { y: -1; width: parent.width; height: 2; color: root.line }
            Repeater {
                model: [["シ", 16, -6], ["ー", 50, 0], ["ン", 84, 6]]
                Text { required property var modelData; x: modelData[1]; anchors.verticalCenter: parent.verticalCenter; rotation: modelData[2]; text: modelData[0]; color: Look.light ? root.s.muted : "#a9a69d"; renderType: Text.CurveRendering; font { family: root.s.display; pixelSize: 19 } }
            }
        }
        Image { visible: reach.hovered; x: 5; y: -2; width: 167; height: 46; sourceSize: Qt.size(width, height); source: reach.hovered ? Pieces.page(root.s.sheet, root.s.black, root.s.acc, end.hot) : "" }
        Reach {
            id: reach
            x: 5; width: 165; height: 44
            Repeater {
                model: root.buttons
                MouseArea {
                    required property var modelData
                    required property int index
                    x: [0, 58, 115][index]; width: [58, 57, 50][index]; height: 44
                    hoverEnabled: true
                    onContainsMouseChanged: if (containsMouse) end.hot = index; else if (end.hot === index) end.hot = -1
                    onClicked: modelData()
                }
            }
        }
    }
}
