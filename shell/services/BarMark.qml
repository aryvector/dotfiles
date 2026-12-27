import QtQuick
import QtQuick.Effects
import qs.core

// One thing in a bar: its sign and its number, the clicks, and the word for the pointer. The theme gives the drawings, the
// letters and the ground, which is a child with z: -1. It is as high as the bar and reaches to its neighbours: no strip between
// two of them that takes no click.
MouseArea {
    id: root
    property string what
    property var mark: Marks.all[what]
    property url from
    property var tip: null           // the BarWord of the theme
    property string word: mark.word
    property bool pale: Look.light   // what is under it, for the drawing
    property color ink               // of the number
    property color lit: "transparent"        // drawing and number under the pointer; only for drawings of one colour
    property color paint: turned ? lit : "transparent"     // the drawing in another colour
    property color cast: "transparent"                     // printed a second time beside it, in this
    property int size: 24
    property real gap: 22            // to the next
    property real pad: 0             // inside its ground
    property real most: 10000        // for the words of the song
    property Component gauge         // between the drawing and the number
    property alias spacing: inside.spacing
    property alias font: says.font
    property alias align: says.horizontalAlignment
    property real lean: 0            // of the number
    property real drop: 0            // a font that stands too high in its line
    property real down: 0            // everything stands this much under the middle of the bar
    readonly property bool turned: containsMouse && lit.a > 0
    property real held: 0            // it does not shrink away from the pointer, as the volume does on a click
    readonly property real bare: Math.max(inside.width, held) + 2 * pad
    readonly property int one: 1     // to count them
    readonly property real full: says.implicitWidth        // of the words, uncut
    property var act: null           // a theme that does another thing on a click: a function of the event, true when it did
    signal opens(string list)

    visible: mark.here
    width: bare + gap
    height: parent?.height ?? 0
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    onContainsMouseChanged: { held = containsMouse ? inside.width : 0; tip?.over(root, containsMouse) }
    onPressed: tip?.over(root, false)        // it has said what it is
    onClicked: event => { if (act?.(event)) return; const list = Marks.click(what, event); if (list) opens(list) }
    onWheel: event => { if (what === "vol") Audio.wheel(event); else event.accepted = false }

    Row {
        id: inside
        x: root.gap / 2 + root.pad
        anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: root.down }
        spacing: 8
        BarSign {
            anchors.verticalCenter: parent.verticalCenter
            from: root.from; name: root.mark.sign; pale: root.pale; size: root.size
            layer {
                enabled: root.paint.a > 0 || root.cast.a > 0
                effect: MultiEffect { brightness: root.paint.a ? root.pale ? 0.9 : 0.1 : 0; colorization: root.paint.a; colorizationColor: root.paint; shadowEnabled: root.cast.a > 0; shadowColor: root.cast; shadowBlur: 0; shadowHorizontalOffset: -4; shadowVerticalOffset: 2 }
            }
        }
        Loader { active: !!root.gauge; visible: active; anchors.verticalCenter: parent.verticalCenter; sourceComponent: root.gauge }
        Text {
            id: says
            visible: root.mark.value !== ""
            anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: root.drop }
            width: Math.ceil(Math.min(root.most, Math.max(implicitWidth, room.advanceWidth)))
            text: root.mark.value
            textFormat: Text.PlainText
            elide: Text.ElideRight
            maximumLineCount: 1
            color: root.turned ? root.lit : root.ink
            transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -root.lean, 0, root.lean * says.height / 2, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
        }
        BarSign { visible: root.mark.tail !== ""; anchors.verticalCenter: parent.verticalCenter; from: root.from; name: root.mark.tail; pale: root.pale; size: 16 }
    }
    TextMetrics { id: room; font: says.font; text: root.mark.widest }
}
