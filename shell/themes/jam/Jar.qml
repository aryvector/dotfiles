import QtQuick

// A jar with a cloth over its lid, and jam in it as high as `value`, 0 to 1. Its label says what it is.
Item {
    id: root
    required property var t
    required property var c
    property bool light: true
    property real value: 0
    property string name
    property string number
    property string note
    width: 190; height: 330
    Rectangle {
        id: glass
        x: 6; y: 50; width: parent.width - 12; height: parent.height - 50
        radius: 42
        color: root.light ? "#f6ead6" : "#2a100c"
        border { width: 5; color: root.c.line }
    }
    BorderImage {
        id: fill
        // Its uneven top and its round foot keep their shape, the middle gets longer.
        readonly property real k: (glass.width - 8) / 255
        x: glass.x + 4; y: glass.y + glass.height - 4 - height * k
        width: 255; readonly property real full: Math.max(24, (glass.height - 12) / k * Math.min(1, root.value || 0))
        height: Math.max(140, full)
        scale: k; transformOrigin: Item.TopLeft
        transform: Scale { origin.y: 140 * fill.k; yScale: Math.min(1, fill.full / 140) }
        source: root.t.dir + "art/jar.png"
        border { top: 60; bottom: 78 }
        smooth: true
    }
    Rectangle { x: glass.x + 18; y: glass.y + 34; width: 10; height: glass.height * .34; radius: 5; color: "#90ffffff" }
    Image { x: -6; y: 0; width: parent.width + 12; height: 82; source: root.t.dir + "art/lid" + (root.light ? "" : "-night") + ".png"; mipmap: true }
    Paper {
        x: Math.max(7, Math.min(22, (root.width - 112) / 2)); y: 148; width: root.width - 2 * x; height: 140
        c: root.c; seed: 5 + root.name.length; r: 14; casts: false
        Word { t: root.t; y: 12; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.name; color: root.c.muted; font.pixelSize: 20 }
        Big { t: root.t; y: 38; x: 6; width: parent.width - 12; height: 54; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 20; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: root.number; color: root.c.fg; font.pixelSize: 44 }
        Word { t: root.t; y: 98; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.note; color: root.c.muted; font.pixelSize: 18 }
    }
}
