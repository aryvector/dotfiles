import QtQuick
import qs.core
import qs.services

// The edge of a ThemedWindow and its head, the way each theme draws its own windows: "settings" in the theme.json.
Item {
    id: root
    required property var w              // ThemedWindow
    property string title: "settings"
    property string section
    signal closed
    readonly property var s: w.s
    readonly property var c: w.c
    readonly property string head: s.head

    // The block a window throws. [dx, dy, colour]
    Rectangle { visible: !!root.s.cast; x: root.s.cast?.[0] ?? 0; y: root.s.cast?.[1] ?? 0; width: parent.width; height: parent.height; radius: root.s.radius; color: root.w.colour(root.s.cast?.[2]) }
    Rectangle {
        id: box
        anchors.fill: parent
        color: root.c.bg
        radius: root.s.radius
        border { width: root.s.line; color: root.w.colour(root.s.edge) }
    }

    // ---- a band over the whole width
    Rectangle { visible: root.head === "line"; width: parent.width; height: 6; color: root.w.colour(root.s.mark) }
    Rectangle { visible: root.head === "band"; x: root.s.line; y: root.s.line; width: parent.width - 2 * x; height: 104; color: root.w.colour(root.s.mark) }
    // The grey wedge of the test card.
    Row {
        visible: root.head === "wedge"
        x: root.s.line; y: root.s.line
        Repeater {
            model: ["f1f4e4", "cfd5c2", "aab3a0", "868f7e", "646c5e", "474d43", "2f332c", "151712"]
            Rectangle { required property string modelData; width: (root.width - 2 * root.s.line) / 8; height: 14; color: "#" + modelData }
        }
    }
    // The tape slid: the head stands beside the window.
    Item {
        visible: root.head === "rip"
        x: -22; width: parent.width; height: 104
        Rectangle { anchors.fill: parent; color: root.w.colour(root.s.mark) }
        Rectangle { x: 60; y: parent.height - 3; width: parent.width * 0.4; height: 3; color: root.c.ink }
    }
    // Two corners are lit, as on every panel of the deck.
    Repeater {
        model: root.head === "bracket" ? 2 : 0
        Item {
            required property int index
            x: index ? root.width - 40 : 0; y: index ? root.height - 40 : 0
            width: 40; height: 40
            Rectangle { y: parent.index ? 37 : 0; width: 40; height: 3; color: root.w.accent }
            Rectangle { x: parent.index ? 37 : 0; width: 3; height: 40; color: root.w.accent }
        }
    }
    Rectangle { visible: root.head === "tab"; x: root.s.line; y: root.s.line; width: small.implicitWidth + 40; height: 34; color: root.c.fg }
    Text { id: small; visible: root.head === "tab"; x: root.s.line + 20; y: root.s.line; height: 34; verticalAlignment: Text.AlignVCenter; text: "// " + root.section; color: root.c.bg; font { family: root.w.t.fonts.mono; pixelSize: 16; bold: true; features: { "calt": 0 } } }
    // A leaning plate over the upper edge.
    Rectangle {
        visible: root.head === "plate"
        x: 34; y: -34
        width: name.implicitWidth + 64; height: 96
        color: root.c.fg
        antialiasing: true
        transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.2126, 0, 10, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
    }

    Text {
        id: name
        readonly property bool plate: root.head === "plate"
        x: plate ? 62 : root.head === "rip" ? 24 : 40
        y: plate ? -34 : root.head === "tab" ? 40 : root.head === "wedge" ? 20 : 8
        height: plate ? 96 : root.head === "tab" ? 78 : 96
        verticalAlignment: Text.AlignVCenter
        text: root.title
        color: plate ? root.c.bg : root.head === "band" || root.head === "rip" ? root.w.colour(root.s.onMark) : root.c.fg
        font { family: root.w.t.fonts[root.s.big]; pixelSize: root.s.size; bold: root.s.bold ?? false; capitalization: root.s.caps ? Font.AllUppercase : Font.MixedCase }
        transform: Matrix4x4 { matrix: Qt.matrix4x4(1, name.plate ? -0.1405 : 0, 0, name.plate ? 8 : 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
    }
    Rectangle { visible: root.head === "rule"; x: 40; y: 108; width: parent.width - 80; height: 2; color: root.c.fg }

    // ---- the way out for the mouse
    Rectangle {
        id: close
        anchors { right: parent.right; rightMargin: root.head === "rip" ? 46 : 28; top: parent.top; topMargin: 28 }
        width: 48; height: 48
        radius: root.s.radius ? 24 : 0
        color: over.hovered ? root.w.fill : "transparent"
        readonly property color ink: over.hovered ? root.w.inFill : root.head === "band" || root.head === "rip" ? root.w.colour(root.s.onMark) : root.c.fg
        border { width: root.s.line > 1 ? 2 : 1; color: over.hovered ? root.w.fill : root.head === "band" || root.head === "rip" ? ink : root.c.muted }
        Repeater { model: [45, -45]; Rectangle { required property int modelData; anchors.centerIn: parent; width: 22; height: 2; rotation: modelData; antialiasing: true; color: close.ink } }
        HoverHandler { id: over }
        TapHandler { onTapped: root.closed() }
    }
}
