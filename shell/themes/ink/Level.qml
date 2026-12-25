import QtQuick
import Quickshell.Services.Pipewire

// One level: a name, a stroke of ink and a number, or the stroke alone. Click, drag or wheel sets it, the name or the number mutes.
Item {
    id: root
    required property var k
    property var node: null              // of Pipewire. Without one: value and moved
    property string label
    property real value: node?.audio?.volume ?? 0
    property bool dim: node?.audio?.muted ?? false
    property string note                 // instead of a number that nobody knows
    signal moved(real value)
    function put(v) {
        v = Math.round(100 * Math.max(0, Math.min(Math.max(1, value), v))) / 100;
        if (!node?.audio) return moved(v);
        node.audio.volume = v;
        node.audio.muted = false;
    }
    function mute() { if (node?.audio) node.audio.muted = !node.audio.muted }
    width: parent?.width ?? 0
    height: 30

    PwObjectTracker { objects: root.node ? [root.node] : [] }
    Mono { k: root.k; anchors.verticalCenter: parent.verticalCenter; width: 100; text: root.label; color: root.k.c.muted }
    MouseArea { visible: root.label; width: 100; height: parent.height; onClicked: root.mute() }
    Mono { visible: root.note; k: root.k; x: 112; anchors.verticalCenter: parent.verticalCenter; text: root.note }
    Item {
        id: gauge
        visible: !root.note
        x: root.label ? 112 : 0; width: parent.width - (root.label ? 176 : 0); height: parent.height
        Rectangle { y: 15; width: parent.width; height: 1; color: root.k.c.fg }
        Rectangle { y: 11; width: parent.width * Math.min(1, root.value); height: 9; color: root.dim ? root.k.c.line : root.k.c.fg }
    }
    MouseArea {
        visible: !root.note
        x: gauge.x; width: gauge.width; height: parent.height
        preventStealing: true
        onPressed: event => root.put(event.x / width)
        onPositionChanged: event => root.put(event.x / width)
        onWheel: event => root.put(root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))
    }
    Mono { visible: !root.note && root.label; k: root.k; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: root.dim ? "off" : Math.round(100 * root.value) + "%"; color: root.dim ? root.k.c.muted : root.k.c.fg; font.bold: true }
    MouseArea { visible: !root.note && root.label; anchors.right: parent.right; width: 60; height: parent.height; onClicked: root.mute() }
}
