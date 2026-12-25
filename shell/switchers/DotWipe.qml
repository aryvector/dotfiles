import QtQuick

// A picture with round holes on a grid of 44, larger where the wipe has passed: from nothing at 0 to all of it at 1.
ShaderEffect {
    property Item from
    property real progress: 0
    property real cell: 44
    readonly property size area: Qt.size(width, height)
    readonly property var source: ShaderEffectSource { sourceItem: from; hideSource: true }
    fragmentShader: "dots.frag.qsb"
}
