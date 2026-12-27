import QtQuick
import QtQuick.Shapes

// The shark that gets longer: 0 is a small one, 1 reaches the end of the thread. With `slides` it can be pulled, clicked and turned with the wheel.
Item {
    id: root
    required property var t
    required property var c
    property bool light: true
    property real value: 0
    property bool slides: false
    property bool asleep: false     // muted, or nothing plays
    signal moved(real value)
    height: 74
    readonly property real k: height / 74
    readonly property real least: 262 * k      // its head and its tail
    readonly property real part: Math.max(0, Math.min(1, value || 0))
    readonly property real long: least + (width - least) * part

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: root.c.fg; strokeWidth: 5 * root.k
            strokeStyle: ShapePath.DashLine; dashPattern: [2.6, 1.900]; capStyle: ShapePath.RoundCap
            fillColor: "transparent"
            startX: Math.min(root.width - 6, root.long + 12); startY: 0.6 * root.height
            PathLine { x: root.width - 4; y: 0.6 * root.height }
        }
    }
    Item {
        y: -26 * root.k
        width: root.long / root.k; height: 118
        scale: root.k
        transformOrigin: Item.TopLeft
        opacity: root.asleep ? 0.55 : 1
        Sewn { t: root.t; light: root.light; name: "back"; x: 0.46 * parent.width - 40; y: -8; width: 76; height: 41 }
        // Its ends keep their size, so the middle of the picture is pulled.
        // While it is small the fin below it would be pressed into a line: it is cut off.
        Item {
            width: parent.width; height: clip ? 98 : 118
            clip: parent.width < 300
            BorderImage {
                source: root.t.dir + "art/long" + (root.light ? ".png" : "-night.png")
                width: parent.width * 3; height: 354
                scale: 1 / 3
                transformOrigin: Item.TopLeft
                border { left: 360; right: 420; top: 0; bottom: 0 }
            }
        }
    }
    MouseArea {
        anchors { fill: parent; topMargin: -10; bottomMargin: -10 }
        enabled: root.slides
        preventStealing: true
        function go(x) { root.moved(Math.round(100 * Math.max(0, Math.min(1, (x - root.least + 40 * root.k) / (width - root.least)))) / 100) }
        onPressed: event => go(event.x)
        onPositionChanged: event => go(event.x)
        onWheel: event => root.moved(Math.max(0, Math.min(Math.max(1, root.value), root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
