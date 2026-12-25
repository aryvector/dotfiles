import QtQuick

// "// signal", at the other end how it stands, and a dashed rule under both. Something can be behind it.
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
    height: 45
    Mono { t: root.t; y: 13; text: "// " + root.text; color: root.c.muted; font { pixelSize: 14; letterSpacing: 1.1 } }
    Mono { id: says; t: root.t; y: 13; anchors { right: parent.right; rightMargin: root.turns ? 76 : 0 } width: Math.min(implicitWidth, parent.width - 200); text: root.more + (root.opens ? " >" : ""); color: over.containsMouse ? root.c.fg : root.calm ? root.c.muted : root.c.acc; font.pixelSize: 14 }
    MouseArea { id: over; enabled: root.opens; anchors { fill: says; margins: -10 } hoverEnabled: true; onClicked: root.clicked() }
    Row {
        visible: root.turns
        anchors.right: parent.right
        y: 7
        spacing: 4
        Repeater { model: [-1, 1]; Press { required property int modelData; t: root.t; c: root.c; width: 30; height: 30; text: modelData < 0 ? "<" : ">"; onClicked: root.turned(modelData) } }
    }
    Dashes { y: 44; width: parent.width; height: 1; color: root.c.muted }
}
