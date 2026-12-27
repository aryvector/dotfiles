import QtQuick

// A round button of cloth. The one that is on, or that matters, is navy like her collar.
Item {
    id: root
    required property var t
    required property var c
    property string text
    property string sign
    property bool on: false
    property bool button: true
    property color tone: c.navy
    property color letters: on ? c.onNavy : c.fg
    property real size: 21
    property real most: 400
    readonly property real wish: name.implicitWidth + 40      // of one without a sign, before `most`
    readonly property alias hovered: over.containsMouse
    signal clicked
    signal more
    implicitWidth: inside.width + (text ? 40 : 20)
    implicitHeight: 44

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.on ? over.containsMouse ? Qt.lighter(root.tone, 1.15) : root.tone : over.containsMouse ? root.c.raised : root.c.field
        border { width: 4; color: root.c.line }
    }
    Row {
        id: inside
        anchors.centerIn: parent
        spacing: 9
        Sign { visible: root.sign; anchors.verticalCenter: parent.verticalCenter; name: root.sign; size: root.size + 3; color: root.letters }
        Txt { id: name; visible: text; t: root.t; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, root.most); text: root.text; color: root.letters; font { pixelSize: root.size; weight: Font.DemiBold } }
    }
    MouseArea { id: over; anchors.fill: parent; enabled: root.button; hoverEnabled: enabled; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? root.more() : root.clicked() }
}
