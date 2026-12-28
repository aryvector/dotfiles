import QtQuick
import qs.services
import "../../services/share.js" as Share

// One notification in the list behind the bell. A click opens it, a second one or "more" shows a long one whole.
Item {
    id: root
    required property var t
    required property var c
    required property var note
    property bool open: false
    readonly property bool longer: open || body.truncated || title.truncated
    readonly property bool chosen: Notifs.chosen === note
    height: Math.max(text.height, picture.visible ? 88 : 0) + 20

    Sheet { visible: root.chosen || over.containsMouse; anchors.fill: parent; fill: root.c.ghost; ink: root.c.acc; thick: root.chosen ? 4 : 0; seed: 8 }
    Rectangle { visible: root.note.critical; width: 6; height: parent.height; color: root.c.hot }
    MouseArea {
        id: over
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => {
            if (event.button === Qt.RightButton) return root.note.drop();
            if (!root.note.answers && root.longer) root.open = !root.open;
            root.note.click();
        }
    }
    Image {
        id: picture
        x: 14; y: 12
        visible: status === Image.Ready
        width: 84; height: 84
        source: root.note.picture
        sourceSize.width: 168
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
    }
    Column {
        id: text
        x: picture.visible ? 112 : 14; y: 10
        width: root.width - x - 12
        spacing: 2
        Item {
            width: parent.width; height: 38
            Say { id: title; t: root.t; anchors.verticalCenter: parent.verticalCenter; width: parent.width - side.width - 14; text: root.note.title || root.note.body.replace(/\s+/g, " "); color: root.note.read ? root.c.fg : root.c.hot }
            Row {
                id: side
                anchors.right: parent.right
                height: parent.height
                spacing: 12
                Say { t: root.t; size: 24; anchors.verticalCenter: parent.verticalCenter; visible: root.longer; text: root.open ? "less" : "more"; color: root.c.acc; MouseArea { anchors { fill: parent; margins: -8 } onClicked: root.open = !root.open } }
                Say { t: root.t; size: 24; anchors.verticalCenter: parent.verticalCenter; text: Settings.time(root.note.at); color: root.c.muted }
                Plate { c: root.c; width: 38; height: 38; hot: drop.containsMouse; Sign { anchors.centerIn: parent; size: 22; thick: 3; name: "x"; ink: root.c.fg } MouseArea { id: drop; anchors.fill: parent; hoverEnabled: true; onClicked: root.note.drop() } }
            }
        }
        Flickable {
            visible: root.note.body && root.note.title
            width: parent.width
            height: Math.min(contentHeight, 360)
            contentHeight: body.height
            clip: contentHeight > height
            interactive: clip
            enabled: clip           // else it keeps a click on the text for itself
            boundsBehavior: Flickable.StopAtBounds
            Say {
                id: body
                t: root.t; size: 24
                width: parent.width
                text: root.note.body
                color: root.c.muted
                elide: root.open ? Text.ElideNone : Text.ElideRight
                maximumLineCount: root.open ? 1000 : 2
                wrapMode: Text.Wrap
                lineHeightMode: Text.FixedHeight; lineHeight: 34
            }
        }
        Row {
            id: acts
            readonly property real most: Share.most(acts, text.width)
            visible: root.note.actions.length > 0
            topPadding: 8
            spacing: 12
            Repeater { model: root.note.actions; Press { required property var modelData; width: Math.min(wish, acts.most); t: root.t; c: root.c; height: 48; size: 24; text: modelData.text; onClicked: root.note.run(modelData.id) } }
        }
    }
}
