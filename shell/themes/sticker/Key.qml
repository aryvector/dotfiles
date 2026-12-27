import QtQuick

// A square button on a label. The one that is on, or that matters, is dark on paper and light at night.
Rectangle {
    id: root
    required property var t
    required property var c
    property string text
    property string sign
    property bool on: false
    property bool button: true
    property real size: 21
    property real most: 400
    property color letters: on ? c.card : c.fg
    readonly property alias hovered: over.containsMouse
    signal clicked
    signal more
    implicitWidth: inside.width + (text ? 40 : 20)
    implicitHeight: 44
    color: on ? c.fg : c.ghost
    Rectangle { anchors.fill: parent; visible: over.containsMouse; color: root.letters; opacity: 0.16 }
    Row {
        id: inside
        anchors.centerIn: parent
        spacing: 9
        Sign { visible: root.sign; anchors.verticalCenter: parent.verticalCenter; name: root.sign; size: root.size + 3; color: root.letters }
        Txt { visible: text; t: root.t; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, root.most); text: root.text; color: root.letters; font { pixelSize: root.size; weight: Font.ExtraBold } }
    }
    MouseArea { id: over; anchors.fill: parent; enabled: root.button; hoverEnabled: enabled; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? root.more() : root.clicked() }
}
