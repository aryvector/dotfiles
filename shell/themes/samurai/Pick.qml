import QtQuick

// One line to choose from. Red when it is the one in use.
Lean {
    id: root
    required property var s
    property bool on: false
    property string sign
    property int bars: -1            // 0 to 4 in place of the sign: how strong a signal is
    property string text
    property string note
    property string count            // large, at the right
    property bool locked: false
    signal clicked
    readonly property color words: on ? s.onRed : s.fg
    implicitWidth: 560
    implicitHeight: 60
    fill: on ? s.acc : over.containsMouse ? s.over : s.row
    tail: on ? "#e0402a" : "transparent"
    tailed: 70
    Sign { visible: root.bars < 0; x: 24; anchors.verticalCenter: parent.verticalCenter; width: 26; height: 26; name: root.sign; ink: root.words }
    Row {
        visible: root.bars >= 0
        x: 24; y: 16
        spacing: 3
        Repeater { model: 4; Lean { required property int index; y: 18 - 6 * index; width: 8; height: 8 + 6 * index; by: 3; fill: index < root.bars ? root.words : root.on ? "#b5301b" : root.s.off } }
    }
    Mono { x: 76; y: 9; width: parent.width - x - Math.max(76, amount.width + 46); s: root.s; color: root.words; font { pixelSize: 18; bold: true } text: root.text }
    Mono { x: 73; y: 34; width: parent.width - x - 76; s: root.s; color: root.on ? root.s.onRed2 : root.s.muted; font.pixelSize: 15; text: root.note }
    Big { id: amount; anchors { right: parent.right; rightMargin: 34; verticalCenter: parent.verticalCenter } s: root.s; color: root.words; font.pixelSize: 36; text: root.count }
    Sign { visible: root.locked; anchors { right: parent.right; rightMargin: 30; verticalCenter: parent.verticalCenter } width: 20; height: 20; name: "lock"; ink: root.on ? root.s.onRed : root.s.muted }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
