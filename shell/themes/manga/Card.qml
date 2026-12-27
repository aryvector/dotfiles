import QtQuick
import QtQuick.Shapes
import "room.js" as Room

// A panel on the bent wall. Its edges follow the bend; what stands in it lies straight and is turned with the middle of the panel.
Item {
    id: root
    required property var s
    required property var place       // [from r, to r, from angle, to angle, size], see room.js
    property bool paper: false       // printed on paper, also in the dark
    property color fill: paper ? s.sheet : s.panel
    readonly property real wide: inside.width
    // As far as the lower edge reaches at the sides, where it is highest. `spare` is what is left when the content needs `need` of it.
    readonly property real tall: (place[1] * Math.cos((place[3] - place[2]) / 2 * Room.RAD) - place[0]) / place[4]
    property real need: 0
    readonly property real spare: Math.max(0, tall - need)
    default property alias content: inside.data
    function at(x, y) { return inside.mapToItem(null, x, y) }

    readonly property real middle: (place[2] + place[3]) / 2
    readonly property var corners: Room.sector(place).map(p => Qt.point(p[0], p[1]))
    Shape {
        preferredRendererType: Shape.CurveRenderer
        ShapePath { fillColor: "#0a0a0a"; strokeColor: "#0a0a0a"; strokeWidth: 26 * root.place[4]; joinStyle: ShapePath.MiterJoin; PathPolyline { path: [...root.corners, root.corners[0]] } }
        ShapePath { fillColor: root.fill; strokeColor: root.paper ? "#0a0a0a" : root.s.fg; strokeWidth: 5 * root.place[4]; joinStyle: ShapePath.MiterJoin; PathPolyline { path: [...root.corners, root.corners[0]] } }
    }
    Item {
        id: inside
        readonly property var origin: Room.at(root.place[0], root.middle)
        x: origin[0]; y: origin[1]
        width: (root.place[3] - root.place[2]) * Room.RAD * root.place[0] / root.place[4]
        height: (root.place[1] - root.place[0]) / root.place[4]
        transform: [Translate { x: -inside.width / 2 }, Scale { xScale: root.place[4]; yScale: root.place[4] }, Rotation { angle: -root.middle }]
    }
}
