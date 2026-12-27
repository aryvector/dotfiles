import QtQuick
import QtQuick.Shapes
import "codes.js" as Codes

// A bar code. With a `part` below 1 the bars after it are in the colour `rest`: so it tells how much there is of something.
Item {
    id: root
    property int seed: 77
    property bool thin: false
    property real part: 1
    property color ink
    property color rest: "transparent"
    property string path: width > 0 && height > 0 ? Codes.code(Math.round(width), Math.round(height), seed, thin) : ""
    component Bars: Shape { property alias ink: bars.fillColor; ShapePath { id: bars; strokeColor: "transparent"; PathSvg { path: root.path } } }
    Bars { visible: root.part < 1; ink: root.rest }
    Item { clip: root.part < 1; width: root.width * Math.max(0, Math.min(1, root.part || 0)); height: root.height; Bars { ink: root.ink } }
}
