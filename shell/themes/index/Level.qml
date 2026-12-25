import QtQuick
import Quickshell.Services.Pipewire

// A name, a line and a number: click, drag or turn the wheel. With a `node` it is the sound of that one, and a click on its name mutes it.
Item {
    id: root
    required property var s
    property string label
    property var node: null
    property real side: 150
    property real value: node?.audio?.volume ?? 0
    property bool dim: node?.audio?.muted ?? false
    property string note           // instead of a number that nobody knows
    signal moved(real value)
    width: parent?.width ?? 0
    height: 36
    function put(v) {
        if (!node) return moved(v);
        if (!node.audio) return;
        node.audio.volume = v;
        node.audio.muted = false;
    }
    PwObjectTracker { objects: root.node ? [root.node] : [] }
    Mono {
        anchors.verticalCenter: parent.verticalCenter
        width: root.side - 14
        s: root.s
        color: mute.containsMouse ? root.s.accText : root.s.fg
        font.pixelSize: 15
        text: root.label
        MouseArea { id: mute; anchors { fill: parent; margins: -8 } enabled: !!root.node; hoverEnabled: enabled; onClicked: if (root.node.audio) root.node.audio.muted = !root.dim }
    }
    Mono { visible: root.note; x: root.side; anchors.verticalCenter: parent.verticalCenter; s: root.s; color: root.s.muted; font.pixelSize: 15; text: root.note }
    Rectangle {
        id: track
        visible: !root.note
        anchors { left: parent.left; leftMargin: root.side; right: parent.right; rightMargin: 66; verticalCenter: parent.verticalCenter }
        height: 8
        color: root.s.ghost
        Rectangle { width: parent.width * Math.max(0, Math.min(1, root.value)); height: parent.height; color: root.dim ? root.s.muted : root.s.acc }
        MouseArea {
            anchors { fill: parent; topMargin: -14; bottomMargin: -14 }
            preventStealing: true
            function go(x) { root.put(Math.round(100 * Math.max(0, Math.min(1, x / width))) / 100) }
            onPressed: event => go(event.x)
            onPositionChanged: event => go(event.x)
            onWheel: event => root.put(Math.max(0, Math.min(Math.max(1, root.value), root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
        }
    }
    Mono { visible: !root.note; anchors { right: parent.right; verticalCenter: parent.verticalCenter } s: root.s; color: root.dim ? root.s.muted : root.s.fg; font.pixelSize: 15; text: root.dim ? "off" : Math.round(100 * root.value) }
}
