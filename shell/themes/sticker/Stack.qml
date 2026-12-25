import QtQuick

// A sticker in the dock with its letter, on top of up to two others when the app has more windows.
Item {
    id: root
    required property var t
    property var app
    property int count: 1
    property string letter
    property bool lit: false
    property bool faded: false
    property real size: 68
    width: size; height: size
    component Copy: Sticker { t: root.t; app: root.app; width: root.size; height: root.size }
    Copy { visible: root.count > 2; rotation: -12; x: -0.1 * root.size; y: -0.04 * root.size }
    Copy { visible: root.count > 1; rotation: 12; x: 0.1 * root.size; y: -0.04 * root.size }
    Copy { opacity: root.faded ? 0.38 : 1 }
    Rectangle {
        visible: root.count > 3
        x: -0.12 * root.size; y: x
        width: Math.max(height, number.implicitWidth + 12); height: 0.37 * root.size
        radius: height / 2
        color: root.t.dark.pink
        border { width: 2; color: root.t.dark.ink }
        Mono { id: number; t: root.t; anchors.centerIn: parent; text: root.count; color: root.t.dark.ink; font { pixelSize: root.size * 0.21; bold: true } }
    }
    Key {
        visible: root.letter
        t: root.t
        on: root.lit
        size: root.size > 80 ? 20 : 14
        implicitHeight: root.size > 80 ? 40 : 26
        anchors { right: parent.right; rightMargin: -0.14 * root.size; bottom: parent.bottom; bottomMargin: -0.1 * root.size }
        text: root.letter
    }
}
