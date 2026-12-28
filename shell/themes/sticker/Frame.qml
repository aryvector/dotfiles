import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell.Hyprland
import qs.core
import qs.services

// What a tiled window wears: it lies on a label of cream paper. On the strip above it stand the sticker of its program, its name and, in
// use, hologram foil with a row of stickers up to a badge that says ON. Asleep only their places are left. Under the pointer the badge
// is three round stickers: float, maximise, close. Drawn below every window at the size Hyprland's gaps leave, so nothing of it lies on
// what the window shows.
Item {
    id: root
    required property var t
    required property var c
    property var w: null
    property bool on: false
    readonly property var app: Apps.of(w)
    readonly property string called: app.name.toLowerCase()
    // Without the name of the program at its end: its sticker says that.
    readonly property string says: { const words = w ? Apps.title(w) : "", at = words.toLowerCase().lastIndexOf(called.split(" ")[0]), rest = /^(.*\S)\s+[-–—]\s+$/.exec(words.slice(0, Math.max(0, at)))?.[1]; return rest && !/[-–—] .*[-–—] /.test(words.slice(at)) ? rest : words }
    readonly property color head: on ? c.strip : c.idle
    // Where the row begins: behind the name, on a wide window further to the right.
    readonly property real from: Math.max(title.x + title.width + 22, width > 1500 ? width - 844 : 0)
    readonly property bool rowed: width > 420 && width - 84 - from > 150

    // One of the pieces of strip/, all of them drawn around the point where it lies.
    component Piece: Image {
        property string name
        property real size: 56
        width: size; height: size
        source: name ? Qt.resolvedUrl(`strip/${name}.svg`) : ""
        sourceSize: Qt.size(size, size)
    }
    // The band is cut at a slant where the foil begins and ends.
    component Slant: Shape {
        width: 20; height: 42
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeWidth: -1; fillColor: root.head; startX: 0; startY: 0; PathLine { x: 20; y: 0 } PathLine { x: 0; y: 42 } }
    }

    RectangularShadow { anchors.fill: parent; offset.y: 5; blur: 14; color: "#6614183a" }
    Rectangle { anchors.fill: parent; topLeftRadius: 10; topRightRadius: 10; color: root.c.paper }
    Rectangle { x: 6; y: 6; width: parent.width - 12; height: Math.min(42, parent.height - 12); topLeftRadius: 6; topRightRadius: 6; color: root.head }
    Rectangle { visible: root.on; x: 12; y: 6; width: parent.width - 24; height: 3; color: Qt.lighter(root.head, 1.18) }
    Item {
        visible: root.on && root.rowed
        x: root.from; y: 6; width: root.width - x - (end.open ? 172 : 6); height: 42
        clip: true
        Image { x: root.width - 1506 - parent.x; source: Qt.resolvedUrl("strip/foil.svg"); sourceSize: Qt.size(1500, 42) }
        Slant {}
        Slant { visible: end.open; anchors.right: parent.right; rotation: 180 }
    }
    // From the badge to the left, so that they stay where they are when the window or its name grows.
    Repeater {
        model: root.rowed ? Math.floor((root.width - 170 - root.from) / 66) + 1 : 0
        Piece {
            required property int index
            readonly property int nth: 14 - index
            visible: !end.open || index > 1
            x: root.width - 96 - 66 * index - 28; y: 26 + ((nth + 15) % 3 - 1) * 1.5 - 28
            name: ["star", "planet", "bolt", "daisy", "heart", "arrow", "cloud", "plaster"][(nth + 16) % 8] + (root.on ? "" : "-off")
        }
    }
    Big {
        id: title
        t: root.t
        x: 74; y: 33 - baselineOffset
        // The row gives way before the name does: a narrow window has only the name.
        width: Math.min(implicitWidth, Math.max(root.width - 520, root.width > 710 ? 380 : root.width - (end.open ? 282 : 186)))
        text: root.says || root.called
        color: root.on ? root.c.onStrip : root.c.ink
        tight: 0
        font { pixelSize: 22; weight: Font.ExtraBold }
    }
    Emblem { t: root.t; w: root.w; x: 2; y: -8; width: 58 }
    Piece { visible: !end.open; anchors.right: parent.right; anchors.rightMargin: 2; y: -11; size: 72; name: root.on ? "on" : "on-off" }
    Repeater {
        model: end.open ? ["float", "max", "close"] : []
        Piece { required property string modelData; required property int index; x: root.width - 165 + 50 * index; y: -1; size: 54; name: `dot-${modelData}${end.under === index ? "-hot" : ""}` }
    }

    Reach {
        width: parent.width; height: 54
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            onClicked: event => event.button === Qt.MiddleButton ? Windows.close(root.w) : Windows.go(root.w)
        }
        MouseArea {
            id: end
            readonly property bool open: containsMouse
            // Which of the three is under the mouse.
            readonly property int under: !open || mouseX < 17 ? -1 : Math.min(2, Math.floor((mouseX - 17) / 50))
            anchors.right: parent.right
            width: open ? 180 : 80; height: parent.height
            hoverEnabled: true
            onClicked: {
                const to = `"address:0x${root.w.address}"`;
                if (under === 2) Windows.close(root.w);
                else if (under >= 0) Hyprland.dispatch(under ? `hl.dsp.window.fullscreen({ mode = "maximized", window = ${to} })` : `hl.dsp.window.float({ action = "enable", window = ${to} })`);
            }
        }
    }
}
