import QtQuick

// A rule with a mark on it, for a value from 0 to 1: click, drag or turn the wheel. A click on the name mutes.
Item {
    id: root
    required property var t
    required property var c
    property string label
    property real value: 0
    property bool muted: false
    property bool mutes: false
    property string note           // stands there instead of the rule while nobody knows the number
    signal moved(real value)
    signal mute
    width: parent?.width ?? 0
    height: 40

    Mono {
        t: root.t
        anchors.verticalCenter: parent.verticalCenter
        width: 126
        text: root.label
        color: root.c.fg
        font.underline: name.containsMouse
        MouseArea { id: name; anchors { fill: parent; margins: -8 } enabled: root.mutes; hoverEnabled: enabled; onClicked: root.mute() }
    }
    Mono { t: root.t; visible: root.note; x: 130; anchors.verticalCenter: parent.verticalCenter; text: root.note; color: root.c.muted }
    Item {
        id: line
        visible: !root.note
        anchors { left: parent.left; leftMargin: 130; right: parent.right; rightMargin: 66 }
        height: parent.height
        Rectangle { y: 20; width: parent.width; height: 1; color: root.c.muted }
        Rectangle { y: 19; width: mark.x; height: 3; color: root.muted ? root.c.muted : root.c.fg }
        Rectangle { id: mark; x: Math.min(1, root.value) * (parent.width - width); y: 11; width: 9; height: 19; color: root.muted ? root.c.muted : root.c.fg }
        MouseArea {
            anchors.fill: parent
            preventStealing: true
            function go(x) { root.moved(Math.round(100 * Math.max(0, Math.min(1, x / width))) / 100) }
            onPressed: event => go(event.x)
            onPositionChanged: event => go(event.x)
            onWheel: event => root.moved(Math.max(0, Math.min(Math.max(1, root.value), root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
        }
    }
    Mono { t: root.t; visible: !root.note; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: root.muted ? "muted" : Math.round(100 * root.value); color: root.c.muted }
}
