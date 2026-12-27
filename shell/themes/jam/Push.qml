import QtQuick

// A button with an inked edge; one that is `on` is full of jam.
Rectangle {
    id: root
    required property var t
    required property var c
    property string text
    property string sign
    property bool on: false
    property bool can: true
    property real size: 20
    property real most: 420
    readonly property real wish: word.implicitWidth + size * 1.7      // of one without a sign, before `most`
    property bool big: false            // in the brush letters
    readonly property alias hovered: over.containsMouse
    readonly property color ink: on ? c.onAcc : c.fg
    signal clicked
    signal more
    implicitWidth: Math.max(height, inside.implicitWidth + (text ? size * 1.7 : 0)); implicitHeight: size * 2
    radius: Math.min(18, height * .36)
    opacity: can ? 1 : .45
    color: on ? c.acc : over.containsMouse && can ? c.raised : c.card
    border { width: height > 50 ? 4 : 3; color: c.line }
    Row {
        id: inside
        anchors.centerIn: parent
        spacing: root.size * .45
        Sign { visible: root.sign; anchors.verticalCenter: parent.verticalCenter; name: root.sign; size: root.size * 1.25; color: root.ink; thick: 2.8 }
        Word { id: word; visible: root.text; t: root.t; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, root.most); text: root.text; color: root.ink; font { family: root.big ? root.t.fonts.display : root.t.fonts.text; pixelSize: root.size; weight: root.big ? Font.Normal : Font.Medium } }
    }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; enabled: root.can; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? root.more() : root.clicked() }
}
