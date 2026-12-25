import QtQuick
import QtQuick.Shapes

// How the machine is connected: a socket for a cable, three bows for Wi-Fi with as many lit as the signal has, and either
// one with a stroke through it when there is no connection. 18 x 18 at `size` 18. A Shape: a Canvas in here sometimes lost
// its drawing in a change of theme.
Item {
    id: root
    required property color ink
    property color faint: Qt.rgba(ink.r, ink.g, ink.b, 0.3)     // the bows that are not reached
    property int size: 18
    property real thick: 1.8            // of 18
    property bool square: false         // hard corners and whole pixels, for a pixel face
    readonly property bool wifi: Net.kind === "wifi"
    width: size; height: size

    component Line: ShapePath {
        property string d
        strokeWidth: root.thick
        fillColor: "transparent"
        capStyle: root.square ? ShapePath.FlatCap : ShapePath.RoundCap
        joinStyle: root.square ? ShapePath.MiterJoin : ShapePath.RoundJoin
        PathSvg { path: d }
    }
    component Mark: Shape {
        width: 18; height: 18
        preferredRendererType: root.square ? Shape.GeometryRenderer : Shape.CurveRenderer
        transform: Scale { xScale: root.size / 18; yScale: root.size / 18 }
    }
    function lit(i) { return Net.online && i < Net.bows ? ink : faint }

    // The socket from the front: the notch for the clip below, the contacts above.
    Mark {
        visible: !root.wifi
        Line {
            strokeColor: Net.online ? root.ink : root.faint
            d: `M6 15H2V3H16V15H12M6 ${16 - root.thick / 2}V12H12V${16 - root.thick / 2}M6 4V7.500M9 4V7.500M12 4V7.500`
        }
    }
    Mark {
        visible: root.wifi && !root.square
        Line { strokeColor: "transparent"; fillColor: root.lit(0); d: "M7.500 14A1.500 1.500 0 1 0 10.500 14A1.500 1.500 0 1 0 7.500 14Z" }
        Line { strokeColor: root.lit(1); d: "M6.030 11.030A4.200 4.200 0 0 1 11.970 11.030" }
        Line { strokeColor: root.lit(2); d: "M3.626 8.626A7.600 7.600 0 0 1 14.374 8.626" }
        Line { strokeColor: root.lit(3); d: "M1.222 6.222A11 11 0 0 1 16.778 6.222" }
    }
    // Bows of so few pixels run into each other: steps instead.
    Repeater {
        model: root.wifi && root.square ? 4 : 0
        Rectangle {
            required property int index
            readonly property real unit: root.size / 18
            x: Math.round((1 + 4 * index) * unit); width: Math.round(3 * unit)
            y: Math.round(15 * unit) - height; height: Math.round((3 + 3 * index) * unit)
            color: root.lit(index)
        }
    }
    Mark { visible: !Net.online; Line { strokeColor: root.ink; d: "M2 16.500L16 1.500" } }
}
