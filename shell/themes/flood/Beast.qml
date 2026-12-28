import QtQuick
import "beasts.js" as Beasts

// A creature as a black shape, `high` pixels high: granny, serpo, silky, flat, cat, naki.
Item {
    id: root
    property string name: "cat"
    property real high: 60
    property color ink
    readonly property var one: Beasts.all[name] ?? Beasts.all.cat
    readonly property real part: high / one.h
    implicitWidth: one.w * part; implicitHeight: high
    width: implicitWidth; height: implicitHeight
    Cut {
        width: root.width; height: root.height
        fill: root.ink
        path: root.one.d
        transform: [Scale { xScale: root.part / 10; yScale: -root.part / 10 }, Translate { y: root.high }]
    }
}
