import QtQuick

// A name, a tube and a number: click, drag or turn the wheel. A click on the name mutes.
Item {
    id: root
    required property var t
    required property var c
    property string label
    property real value: 0
    property color tone: t.dark.acc
    property bool muted: false
    property bool mutes: false
    property string note           // stands there instead of the tube while nobody knows the number
    signal moved(real value)
    signal mute
    width: parent?.width ?? 0
    height: 38

    Mono {
        t: root.t
        anchors.verticalCenter: parent.verticalCenter
        width: 92
        text: root.label
        color: root.c.muted
        font { pixelSize: 15; underline: name.containsMouse; strikeout: root.muted }
        MouseArea { id: name; anchors { fill: parent; margins: -8 } enabled: root.mutes; hoverEnabled: enabled; onClicked: root.mute() }
    }
    Mono { t: root.t; visible: root.note; x: 100; anchors.verticalCenter: parent.verticalCenter; text: root.note; color: root.c.muted; font.pixelSize: 15 }
    Track {
        visible: !root.note
        c: root.c
        anchors { left: parent.left; leftMargin: 100; right: parent.right; rightMargin: 64; verticalCenter: parent.verticalCenter }
        height: 22
        value: root.value
        tone: root.muted ? root.c.line : root.tone
        slides: true
        onMoved: v => root.moved(v)
    }
    Mono { t: root.t; visible: !root.note; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: root.muted ? "muted" : Math.round(100 * root.value) + "%"; color: root.muted ? root.c.muted : root.c.fg; font { pixelSize: 15; bold: true } }
}
