import QtQuick

// A value as so much of the grey wedge.
Item {
    id: root
    property var t
    property bool light: false
    property real value             // 0 to 1
    property bool off: false
    implicitWidth: 250
    implicitHeight: 36
    component Wedge: Row {
        height: root.height
        Repeater {
            model: 8
            Rectangle { required property int index; width: root.width / 8; height: root.height; color: root.t.wedge[root.light ? "light" : "dark"][index] }
        }
    }
    Wedge { opacity: 0.22 }
    Item { width: root.width * Math.max(0, Math.min(1, root.value)); height: root.height; clip: true; opacity: root.off ? 0.35 : 1; Wedge {} }
}
