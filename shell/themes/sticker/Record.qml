import QtQuick
import QtQuick.Shapes
import Quickshell.Widgets
import qs.core
import qs.services

// What plays as a record, a sticker of 640: the cover is its label, and the rays around it are as long as the last five
// seconds were loud. While it plays it turns in the small steps of a film made by hand.
Item {
    id: root
    required property var t
    required property var c
    property string cover
    readonly property var d: t.dark
    readonly property bool lies: !!Media.player
    property real turn: 0
    width: 640; height: 640
    Connections { target: Media; enabled: Media.playing && Look.motion === "full"; function onWaveChanged() { root.turn = (root.turn + 6) % 360 } }

    Repeater {
        model: 64
        Item {
            required property int index
            anchors.centerIn: parent
            rotation: index * 360 / 64
            Rectangle {
                readonly property real loud: Media.playing ? Math.sqrt(Media.wave[parent.index]) : 0
                x: -8; y: -320 - height + 12
                width: 16; height: 24 + 84 * loud
                topLeftRadius: 6; topRightRadius: 6
                antialiasing: true
                color: [root.d.acc, root.d.acc, root.d.pink, root.d.blue][parent.index % 4]
                border { width: 2; color: root.d.ink }
            }
        }
    }
    component Disc: Rectangle { property real r; anchors.centerIn: parent; width: 2 * r; height: width; radius: r }
    Disc { anchors { horizontalCenterOffset: 10; verticalCenterOffset: 10 } r: 316; color: root.c.shade }
    Disc { r: 316; color: root.d.white }
    Disc { r: 304; color: "#0d0d0f" }
    Repeater { model: [292, 276, 262, 244, 230, 214, 200, 186, 172]; Disc { required property int modelData; r: modelData; color: "transparent"; border { width: modelData === 244 || modelData === 200 ? 4 : 2; color: "#2b2b31" } } }
    // The light on the grooves does not turn.
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: "transparent"; fillColor: "#1cfffdf5"; PathSvg { path: "M320 320L148 82A294 294 0 0 1 250 34ZM320 320L492 558A294 294 0 0 1 390 606Z" } }
    }
    Item {
        anchors.centerIn: parent
        width: 300; height: 300
        rotation: root.turn
        Disc { r: 150; color: root.d.white }
        Disc { r: 144; color: root.d.ink }
        ClippingRectangle {
            anchors.centerIn: parent
            width: 278; height: 278; radius: 139
            color: root.lies ? root.d.pink : root.d.acc
            Item {
                anchors.fill: parent
                visible: art.status !== Image.Ready
                Rectangle { visible: root.lies; width: 278; height: 139; color: root.d.blue }
                Rectangle { visible: root.lies; y: 136; width: 278; height: 5; color: root.d.ink }
                Blink { anchors.centerIn: parent; t: root.t; width: 168; mood: root.lies ? "music" : "sleep" }
            }
            Image { id: art; anchors.fill: parent; source: root.cover; sourceSize: Qt.size(556, 556); fillMode: Image.PreserveAspectCrop; asynchronous: true }
        }
        Disc { visible: art.status === Image.Ready; r: 13; color: root.d.white }
        Disc { visible: art.status === Image.Ready; r: 9; color: root.d.ink }
    }

    // The arm lies on the record only while it plays.
    Item {
        x: 610; y: 60
        rotation: Media.playing ? 24 : 4
        Behavior on rotation { enabled: Look.motion !== "none"; NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }
        component Arm: Shape {
            preferredRendererType: Shape.CurveRenderer
            property alias color: line.strokeColor
            property alias weight: line.strokeWidth
            ShapePath { id: line; fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin; startX: 0; startY: 0; PathLine { x: 0; y: 270 } PathLine { x: -36; y: 330 } }
        }
        Arm { color: root.d.white; weight: 34 }
        Arm { color: root.d.ink; weight: 22 }
        Arm { color: root.d.cream; weight: 13 }
        Rectangle { x: -72; y: 312; width: 50; height: 62; radius: 10; rotation: 31; color: root.d.white; antialiasing: true; Rectangle { anchors { fill: parent; margins: 5 } radius: 7; color: root.d.pink; border { width: 3; color: root.d.ink } antialiasing: true } }
        Rectangle { x: -46; y: -46; width: 92; height: 92; radius: 46; color: root.d.white }
        Rectangle { x: -39; y: -39; width: 78; height: 78; radius: 39; color: root.d.blue; border { width: 4; color: root.d.ink } }
        Rectangle { x: -13; y: -13; width: 26; height: 26; radius: 13; color: root.d.cream; border { width: 4; color: root.d.ink } }
    }
}
