import QtQuick

// "sound" in her hand, at the other end how it stands, over a dotted rule. Something can be behind it.
Item {
    id: root
    required property var t
    required property var c
    property string text
    property string more
    property bool calm: false      // what stands at the other end is nothing to look at
    property bool opens: false
    property bool turns: false     // it is a page of several, with < and > at the end
    signal clicked
    signal turned(int by)
    width: parent?.width ?? 0
    height: 46
    Hand { id: name; size: 14; y: 8; text: root.text; color: root.c.fg }
    Mono { id: says; t: root.t; y: 11; anchors { right: parent.right; rightMargin: root.turns ? 80 : 0 } width: Math.min(implicitWidth, parent.width - name.width - 20 - anchors.rightMargin); text: root.more + (root.opens ? " >" : ""); color: over.containsMouse ? root.c.fg : root.c.muted }
    MouseArea { id: over; enabled: root.opens; anchors { fill: says; margins: -10 } hoverEnabled: true; onClicked: root.clicked() }
    Row {
        visible: root.turns
        anchors.right: parent.right
        y: 6
        spacing: 4
        Repeater { model: [-1, 1]; Press { required property int modelData; t: root.t; c: root.c; width: 32; height: 32; onClicked: root.turned(modelData); Sign { anchors.centerIn: parent; name: modelData < 0 ? "left" : "arr"; ink: root.c.fg } } }
    }
    Dashes { y: 44; width: parent.width; height: 2; color: root.c.line }
}
