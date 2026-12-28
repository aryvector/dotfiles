import QtQuick
import qs.core

// Inari at a run, with red shadows of her behind. She runs once, to where she stands then; her feet are at `foot`.
Item {
    id: root
    property int by: 2                // how large one of her pixels is
    property real foot: 0
    property real from: 0
    property real to: 0
    property bool lively: false
    readonly property string folder: Themes.pictures + "inari/pieces/"
    x: to; y: foot - 26 * by
    width: 49 * by; height: 26 * by
    onVisibleChanged: if (visible && lively) run.restart()
    NumberAnimation on x { id: run; running: false; from: root.from; to: root.to; duration: 260; easing.type: Easing.OutCubic }
    Repeater {
        model: [0.18, 0.32, 0.5]
        Image { required property real modelData; required property int index; x: -(3 - index) * 24 * root.by; width: root.width; height: root.height; smooth: false; opacity: modelData; source: root.visible ? root.folder + "run-red.png" : "" }
    }
    Image { width: root.width; height: root.height; smooth: false; source: root.visible ? root.folder + "run.png" : "" }
}
