import QtQuick

// One message in the list behind "new". A click does what it offers, or else opens a long one.
Item {
    id: root
    required property var t
    required property var c
    required property var note
    property bool open: false
    readonly property bool longer: open || body.truncated || title.truncated
    height: text.height + 28

    Rectangle { anchors.fill: parent; color: over.containsMouse ? root.c.ghost : "transparent" }
    Dashes { visible: root.y > 0; width: parent.width; height: 1; color: root.c.muted }
    Rectangle { visible: root.note.critical; width: 4; height: parent.height; color: root.c.acc }
    MouseArea {
        id: over
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => {
            if (event.button === Qt.RightButton) return root.note.drop();
            if (root.note.answers) return root.note.run("default");
            if (root.longer) root.open = !root.open;
        }
    }
    Column {
        id: text
        x: 20; y: 14
        width: root.width - 40
        spacing: 5
        Item {
            width: parent.width; height: 22
            Mono { t: root.t; width: parent.width - side.width - 16; text: root.note.app.toLowerCase(); color: root.c.muted; font.pixelSize: 14 }
            Row {
                id: side
                anchors.right: parent.right
                spacing: 14
                Mono { t: root.t; visible: root.longer; text: root.open ? "less" : "more"; color: root.c.muted; font.pixelSize: 14 }
                Mono { t: root.t; text: Qt.formatTime(root.note.at, "hh:mm"); color: root.c.muted; font.pixelSize: 14 }
                Mono {
                    t: root.t; text: "×"; color: cross.containsMouse ? root.c.acc : root.c.fg
                    MouseArea { id: cross; anchors { fill: parent; margins: -8 } hoverEnabled: true; onClicked: root.note.drop() }
                }
            }
        }
        Mono { id: title; t: root.t; width: parent.width; text: root.note.title; color: root.c.fg; wrapMode: root.open ? Text.Wrap : Text.NoWrap }
        Flickable {
            visible: root.note.body
            width: parent.width
            height: Math.min(contentHeight, 360)
            contentHeight: body.height
            clip: contentHeight > height
            interactive: clip
            enabled: clip           // else it keeps a click on the text for itself
            boundsBehavior: Flickable.StopAtBounds
            Mono {
                id: body
                t: root.t
                width: parent.width
                text: root.note.body
                color: root.c.muted
                elide: root.open ? Text.ElideNone : Text.ElideRight
                maximumLineCount: root.open ? 1000 : 2
                wrapMode: Text.Wrap
                lineHeight: 1.25
                font.pixelSize: 14
            }
        }
        Row {
            visible: root.note.actions.length > 0
            topPadding: 6
            spacing: 10
            Repeater {
                model: root.note.actions
                Key { required property var modelData; t: root.t; c: root.c; keys: [modelData.text]; button: true; onClicked: root.note.run(modelData.id) }
            }
        }
    }
}
