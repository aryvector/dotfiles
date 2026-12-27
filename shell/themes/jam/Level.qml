import QtQuick

// A drawing, a name and a number, and the jam below them: click, drag or turn the wheel. A click on the name mutes.
Item {
    id: root
    required property var t
    required property var c
    property string label
    property string sign
    property real value: 0
    property bool muted: false
    property bool mutes: false
    property string note           // stands there instead while nobody knows the number
    property real thick: 26
    signal moved(real value)
    signal mute
    width: parent?.width ?? 0
    height: 32 + thick + 10
    Sign { visible: root.sign; y: 1; name: root.sign; size: 28; thick: 2.6; color: root.c.fg }
    Word { t: root.t; x: root.sign ? 40 : 0; y: 1; width: parent.width - x - 80; text: root.label; color: root.c.fg; font { pixelSize: 20; underline: name.containsMouse; strikeout: root.muted } }
    MouseArea { id: name; width: parent.width - 80; height: 30; enabled: root.mutes; hoverEnabled: enabled; onClicked: root.mute() }
    Big { t: root.t; anchors.right: parent.right; y: -1; text: root.note || (root.muted ? "off" : Math.round(100 * root.value)); color: root.muted ? root.c.muted : root.c.fg; font.pixelSize: root.note ? 18 : 26 }
    JamBar { visible: !root.note; t: root.t; c: root.c; y: 34; width: parent.width; height: root.thick; value: root.value; dry: root.muted; slides: true; onMoved: v => root.moved(v) }
}
