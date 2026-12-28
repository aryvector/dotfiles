import QtQuick
import QtQuick.Shapes
import Quickshell.Hyprland
import qs.core
import qs.services
import "kit.js" as Kit

// Above a tiled window: its name on a slab that one stroke went through, and a sword. It is drawn while the window is in use and
// tied into its scabbard while it is not. Under the mouse the cord of the grip opens: float, maximise, close.
Item {
    id: root
    required property var s
    required property var w
    readonly property bool on: w !== null && w === Windows.front
    readonly property bool open: over.containsMouse
    readonly property string says: Apps.title(w) || Apps.of(w).name
    readonly property real named: name.x + name.width + (on ? 69 : 24)
    readonly property real free: width - named - 200                   // for the blade beside the wide grip
    readonly property int blade: [760, 620, 500, 380, 260].find(long => long <= free) ?? 0
    readonly property real rest: s.light ? 0.5 : 1                    // black lacquer is loud on paper
    property real drawn: 1
    height: 44

    onOnChanged: if (on && Look.motion === "full" && !Busy.on) draw.restart()
    NumberAnimation { id: draw; target: root; property: "drawn"; from: 0.1; to: 1; duration: 220; easing.type: Easing.OutQuint }

    component Cut: ShapePath {
        property var at
        strokeWidth: -1
        joinStyle: ShapePath.RoundJoin
        PathPolyline { path: [...at, at[0]].map(p => Qt.point(p[0], 44 + p[1])) }
    }
    component Art: Image { property string name; source: name ? `strip/${name}.svg` : ""; sourceSize: Qt.size(width, height); height: 44 }

    // ---- the name
    Shape {
        visible: !root.on
        preferredRendererType: Shape.CurveRenderer
        Cut { fillColor: root.s.ghost; at: [[0, 0], [7, -32], [root.named, -32], [root.named - 7, 0]] }
        Cut { fillColor: root.s.off; at: [[0, 0], [7, -32], [12, -32], [5, 0]] }
    }
    Shape {
        id: slab
        readonly property real w: root.named - 48
        visible: root.on
        preferredRendererType: Shape.CurveRenderer
        // The red that swells along the edge, up to the sword.
        Cut { readonly property real far: root.width - root.named - 142; fillColor: root.s.deep; at: [[0, 0], [far * .2, -3.5], [far * .5, -5], [far, -4], [far, 0]].map(p => [p[0] + root.named + 8, p[1]]) }
        Cut { readonly property real far: root.width - root.named - 142; fillColor: root.s.acc; at: [[far * .1, 0], [far * .4, -2.4], [far, -2], [far, 0]].map(p => [p[0] + root.named + 8, p[1]]) }
        Cut { strokeColor: Kit.C.black; strokeWidth: 5; fillColor: root.s.acc; at: [[0, 0], [9, -41], [slab.w + 9, -41], [slab.w - 9, 0]] }
        Cut { fillColor: root.s.deep; at: [[0, 0], [2, -8], [slab.w - 5, -8], [slab.w - 9, 0]] }
        Cut { fillColor: "#ffa288"; at: [[9, -41], [slab.w + 9, -41], [slab.w + 7.6, -38], [8.4, -38]] }
        Cut { fillColor: "#fff3d6"; at: [[slab.w - 6, 0], [slab.w + 12, -41], [slab.w + 15, -41], [slab.w - 3, 0]] }
        Cut { strokeColor: Kit.C.black; strokeWidth: 5; fillColor: root.s.acc; at: [[slab.w + 1, 3], [slab.w + 19, -38], [slab.w + 46, -38], [slab.w + 30, 3]] }
        Cut { fillColor: root.s.deep; at: [[slab.w + 1, 3], [slab.w + 4, -4], [slab.w + 33, -4], [slab.w + 30, 3]] }
        Cut { fillColor: "#ffa288"; at: [[slab.w + 19, -38], [slab.w + 46, -38], [slab.w + 45, -35], [slab.w + 18, -35]] }
    }
    Big {
        id: name
        // A narrow window has no blade, so the name gets its place.
        width: Math.min(implicitWidth, Math.max(40, root.width - (root.width > 760 ? 555 : 300)))
        s: root.s; x: root.on ? 23 : 24; base: root.on ? 36 : 38.5
        color: root.on ? root.s.onSlab : root.s.muted
        font.pixelSize: root.on ? 28 : 25
        text: root.says
    }

    // ---- the sword
    Item {
        id: sword
        visible: root.blade > 0
        x: root.width - (root.open ? 174 : 134) - width
        width: root.blade; height: 44
        Shape {
            visible: root.on && root.free - root.blade > 100
            opacity: root.drawn
            preferredRendererType: Shape.CurveRenderer
            Cut { fillColor: root.s.acc; at: [[-60, -9], [200, -7], [40, -4]] }
            Cut { fillColor: root.s.fg; at: [[-24, -26], [-90, -25], [-2, -23]] }
        }
        Item {
            anchors.right: parent.right
            width: parent.width * root.drawn; height: 44
            clip: root.drawn < 1
            Art { visible: root.on; anchors.right: parent.right; width: root.blade; name: root.blade ? "blade-" + root.blade : "" }
        }
        Art { visible: !root.on; opacity: root.rest; anchors.right: parent.right; width: Math.min(620, root.blade); name: root.blade ? "sheath-" + Math.min(620, root.blade) : "" }
    }
    Art { visible: !root.open; opacity: root.on ? 1 : root.rest; x: root.width - 162; width: 158; name: root.on ? "hilt" : "hilt-asleep" }
    Art { visible: root.open; x: root.width - 202; width: 198; name: ["open-tile", "open-grow", "open-close"][over.at] }

    Reach {
        anchors.fill: parent
        MouseArea { anchors.fill: parent; onClicked: Windows.go(root.w) }
        MouseArea {
            id: over
            readonly property int at: Math.max(0, Math.min(2, Math.floor((mouseX - (width - 163)) / 46)))
            anchors.right: parent.right
            width: containsMouse ? 194 : 158; height: 44
            hoverEnabled: true
            onClicked: event => {
                if (event.x < width - 163 || event.x > width - 25) return;
                if (at === 0) Windows.choices(root.w).find(choice => choice.name === "float or tile").run();
                else if (at === 1) Hyprland.dispatch(`hl.dsp.window.fullscreen({ mode = "maximized", window = "address:0x${root.w.address}" })`);
                else Windows.close(root.w);
            }
        }
    }
}
