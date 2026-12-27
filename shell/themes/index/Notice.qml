import QtQuick
import qs.services
import "../../services/share.js" as Share

// One notification, the callout of the site: the accent at its left edge, the program and its icon, the sentence in the serif.
// A click opens it and it stays in the list; the x, a right click or a push to the right takes it out.
Item {
    id: root
    required property var s
    required property var note
    property bool dated: false       // in the list, under the name of its program: only the time it came
    property bool open: false
    readonly property bool longer: open || body.truncated || title.truncated
    readonly property bool chosen: Notifs.chosen === note
    height: card.height + 10

    // Of the card, and once more over the text: a Flickable keeps a press from what is under it.
    component Area: MouseArea {
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        drag { target: card; axis: Drag.XAxis; minimumX: 0 }
        property bool swiped: false
        onPressed: { back.stop(); swiped = false }
        onPositionChanged: if (drag.active) swiped = true
        onReleased: if (card.x > 130) root.note.drop(); else back.start()
        onCanceled: back.start()
        onClicked: event => {
            if (swiped) return;
            if (event.button === Qt.RightButton) return root.note.drop();
            if (!root.note.answers && root.longer) return root.open = !root.open;
            root.note.click();
        }
    }
    Rectangle {
        id: card
        width: root.width
        height: words.height + 26
        color: root.chosen ? root.s.ghost : root.s.card
        border { width: 1; color: root.chosen ? root.s.acc : root.s.line }
        Rectangle { width: root.note.critical ? 8 : 3; height: parent.height; color: root.s.acc }
        Area { anchors.fill: parent }
        // The picture that came with it, printed grey like every picture on this page.
        Rectangle {
            id: picture
            visible: image.status === Image.Ready
            x: 20; y: root.dated ? 16 : 50
            width: 64; height: 64
            color: root.s.tile
            border { width: 1; color: root.s.muted }
            Image { id: image; anchors { fill: parent; margins: 1 } source: root.note.picture; sourceSize: Qt.size(192, 192); fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
        }
        Column {
            id: words
            x: 20; y: 12
            width: parent.width - 30
            spacing: 4
            Item {
                visible: !root.dated
                width: parent.width; height: 30
                Tile { id: face; anchors.verticalCenter: parent.verticalCenter; width: 26; height: 26; bare: true; s: root.s; app: root.note.who }
                Mono {
                    x: 36
                    width: parent.width - x - 100; height: 30
                    verticalAlignment: Text.AlignVCenter
                    s: root.s
                    color: root.s.muted
                    text: root.note.app.toLowerCase() + (root.note.critical ? " · urgent" : "") + " · " + root.note.when
                }
            }
            Serif {
                id: title
                x: picture.visible ? 78 : 0
                width: parent.width - x - (root.dated ? 172 : 8)
                height: root.dated ? Math.max(30, implicitHeight) : implicitHeight
                verticalAlignment: Text.AlignVCenter
                s: root.s
                maximumLineCount: root.open ? 8 : 1
                wrapMode: root.open ? Text.Wrap : Text.NoWrap
                text: root.note.title
            }
            Flickable {
                x: picture.visible ? 78 : 0
                width: parent.width - x - 8
                height: Math.max(picture.visible ? 34 : 0, Math.min(contentHeight, 360))
                contentHeight: body.height
                clip: contentHeight > height
                interactive: clip
                boundsBehavior: Flickable.StopAtBounds
                Area { anchors.fill: parent }
                Mono {
                    id: body
                    width: parent.width
                    height: root.note.body ? implicitHeight : 0
                    s: root.s
                    color: root.s.muted
                    lineHeight: 1.15
                    elide: root.open ? Text.ElideNone : Text.ElideRight
                    maximumLineCount: root.open ? 1000 : 2
                    wrapMode: Text.Wrap
                    text: root.note.body
                }
            }
            Row {
                id: acts
                readonly property real most: Share.most(acts, parent.width - x - 8)
                x: picture.visible ? 78 : 0
                visible: root.note.actions.length > 0
                topPadding: 8
                spacing: 10
                Repeater {
                    model: root.note.actions
                    Pill {
                        width: Math.min(implicitWidth, acts.most)
                        required property var modelData
                        required property int index
                        s: root.s
                        text: modelData.text
                        on: index === 0
                        onClicked: root.note.run(modelData.id)
                    }
                }
            }
        }
        Row {
            anchors { right: parent.right; rightMargin: 10 }
            y: 12
            spacing: 8
            Mono { visible: root.dated; height: 30; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted; text: Settings.time(root.note.at) }
            Repeater {
                model: [root.longer ? root.open ? "less" : "more" : "", "×"]
                Key {
                    id: button
                    required property string modelData
                    visible: modelData
                    width: Math.max(30, implicitWidth); height: 30
                    s: root.s
                    ink: over.containsMouse ? root.s.accText : root.s.fg
                    edge: over.containsMouse ? root.s.acc : root.s.muted
                    size: modelData === "×" ? 22 : 15
                    text: modelData
                    MouseArea {
                        id: over
                        anchors { fill: parent; margins: -4 }
                        hoverEnabled: true
                        onClicked: if (button.modelData === "×") root.note.drop(); else root.open = !root.open
                    }
                }
            }
        }
        NumberAnimation { id: back; target: card; property: "x"; to: 0; duration: 120; easing.type: Easing.OutQuad }
    }
}
