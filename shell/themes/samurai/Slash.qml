import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// One cut in the air where a click has landed, with the cursor samurai:katana. hypr/themes.lua tells of the click when the button is up
// again; nothing here takes the pointer.
PanelWindow {
    id: root
    readonly property real unit: (screen?.height ?? 1440) / 1440
    property real t: 1              // 0 to 1: how far the cut is
    property real turn: 0
    property var sparks: []
    property point at
    function cut(x, y) {
        const on = Quickshell.screens.find(s => x >= s.x && x < s.x + s.width && y >= s.y && y < s.y + s.height);
        if (!on) return;
        screen = on; at = Qt.point(x - on.x, y - on.y);
        turn = (turn > 1.5 ? -.5 : 2.6) + Math.random() * .7;      // to and fro, like two strokes of one sword
        sparks = Array.from({ length: 9 }, () => ({ way: Math.random() * 2 * Math.PI, far: 60 + Math.random() * 62, long: 8 + Math.random() * 16, gold: Math.random() < .4 }));
        run.restart();
    }
    NumberAnimation { id: run; target: root; property: "t"; from: 0; to: 1; duration: 340 }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            const said = event.name === "custom" && /^aryshell click (-?\d+) (-?\d+)$/.exec(event.data);
            if (said) root.cut(Number(said[1]), Number(said[2]));
        }
    }

    visible: t < 1
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { left: true; top: true }
    margins { left: at.x - width / 2; top: at.y - height / 2 }
    implicitWidth: Math.round(270 * unit); implicitHeight: implicitWidth
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-slash"

    Canvas {
        id: air
        width: 270; height: 270
        scale: root.unit; transformOrigin: Item.TopLeft
        Connections { target: root; function onTChanged() { air.requestPaint() } }
        // A crescent from the turn a to the turn b, `wide` in its middle, its outer edge at r.
        function crescent(c, r, a, b, wide, colour) {
            if (b - a < .02) return;
            c.fillStyle = colour; c.beginPath();
            for (let i = 0; i <= 30; i++) { const w = a + (b - a) * i / 30; c.lineTo(r * Math.cos(w), r * Math.sin(w)) }
            for (let i = 30; i >= 0; i--) { const w = a + (b - a) * i / 30, d = r - wide * Math.pow(Math.sin(Math.PI * Math.pow(i / 30, 1.5)), .8); c.lineTo(d * Math.cos(w), d * Math.sin(w)) }
            c.closePath(); c.fill();
        }
        onPaint: {
            const c = getContext("2d"), t = root.t, head = 1 - Math.pow(1 - Math.min(1, t / .42), 3), tail = Math.pow(Math.max(0, (t - .22) / .78), 1.6), thin = 1 - tail;
            c.reset(); c.translate(135, 135); c.rotate(root.turn);
            const a = -1.15 + 2.3 * tail, b = -1.15 + 2.3 * head;
            c.save(); c.scale(1, .95); c.translate(-100, 0);
            crescent(c, 122, a - .04, b + .03, 31 * thin + 5, "#0b0809");
            crescent(c, 119, a, b, 26 * thin, "#c92a14");
            crescent(c, 119, a, b, 19 * thin, "#f9523a");
            crescent(c, 119, a + .05, b, 9 * thin, "#ffffff");
            c.restore();
            // The line the blade has left.
            const l = Math.min(1, t / .25), e = Math.max(0, (t - .3) / .5);
            if (e < 1) for (const [w, colour] of [[7, "#0b0809"], [3, "#ffffff"]]) {
                const half = w * (1 - e) / 2; c.fillStyle = colour; c.beginPath(); c.moveTo(-2, -128 + 128 * e); c.lineTo(half, 0); c.lineTo(-2, (-128 + 256 * l) * (1 - e)); c.lineTo(-half, 0); c.closePath(); c.fill();
            }
            const out = 1 - Math.pow(1 - t, 2);
            for (const s of root.sparks) {
                const x = Math.cos(s.way), y = Math.sin(s.way), d = 14 + s.far * out, n = s.long * (1 - t);
                for (const [w, colour] of [[5.5, "#0b0809"], [2.6, s.gold ? "#f3bf5f" : "#f9523a"]]) { c.lineWidth = w * (1 - t) + .3; c.strokeStyle = colour; c.lineCap = "round"; c.beginPath(); c.moveTo(x * d, y * d); c.lineTo(x * (d + n), y * (d + n)); c.stroke() }
            }
        }
    }
}
