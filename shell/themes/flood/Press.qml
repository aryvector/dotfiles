import QtQuick

// A button: a sign, words, or both. `on`: it stays pressed. `main`: the one that Enter means.
Plate {
    id: root
    required property var t
    property string text
    property string sign
    property int size: 26
    property bool usable: true
    signal clicked
    readonly property color word: main ? c.onTab : on ? c.litFg : c.fg
    readonly property real wish: 36 + (sign ? 28 : 0) + (sign && text ? 10 : 0) + label.implicitWidth      // for services/share.js
    width: row.implicitWidth + 36      // a Shape sets its own implicitWidth
    height: 56
    opacity: usable ? 1 : 0.45
    hot: over.containsMouse
    Row {
        id: row
        x: Math.round((root.width - width) / 2); y: Math.round((root.height - height) / 2) + (over.pressed ? 3 : 0)
        spacing: 10
        Sign { visible: root.sign; name: root.sign; ink: root.word; anchors.verticalCenter: parent.verticalCenter }
        Say { id: label; visible: root.text; t: root.t; size: root.size; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, Math.max(0, root.width - 20 - (root.sign ? 38 : 0))); text: root.text; color: root.word }
    }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; enabled: root.usable; onClicked: root.clicked() }
}
