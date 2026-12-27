import QtQuick

// The sheet that covers the screen and is rolled up from the right, or from below on an upright screen. All sizes in the pixels of
// the design. `pulled` goes from 0, it lies flat, to 1.
ShaderEffect {
    id: root
    required property var c
    property bool upright: false
    property real pulled: 1
    property var pose: upright ? [1540, 1400, 330, 430, 74] : [1370, 1030, 430, 330, 74]     // where the roll begins at the top and the bottom, how much is rolled up, its radius
    readonly property real far: (upright ? height : width) + pose[4]
    readonly property size area: Qt.size(width, height)
    readonly property point fold: Qt.point(far + (pose[0] - far) * pulled, far + (pose[1] - far) * pulled)
    readonly property point rest: Qt.point(Math.min(pose[2], far - fold.x), Math.min(pose[3], far - fold.y))
    readonly property real radius: pose[4]
    readonly property real down: upright ? 1 : 0
    readonly property color front: c.sheet
    readonly property color back: c.back
    readonly property color dark: c.cast
    fragmentShader: "sheet.frag.qsb"
}
