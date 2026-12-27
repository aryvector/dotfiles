import QtQuick
import qs.services
import "../../services/share.js" as Share

// One notification as a speech balloon, the program beside what it says. A click opens it and it stays in the list, a long
// one unfolds first; the x, a right click or a push to the right takes it out.
Item {
    id: root
    required property var s
    required property var note
    property bool dated: false       // in the list, under the name of its program: only the time it came
    property bool open: false
    property real tail: 0            // the newest one points at the bell: how far that is from the right edge
    readonly property bool longer: open || body.truncated || title.truncated
    readonly property bool chosen: Notifs.chosen === note

    height: card.height + (tail ? 44 : 14)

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
    Item {
        id: card
        y: root.tail ? 38 : 7
        width: root.width
        height: Math.max(root.open ? 0 : 128, words.height + (root.open ? 56 : 40))

        Balloon {
            anchors { fill: parent; margins: 6 }
            s: root.s
            fill: root.chosen ? root.s.ghost : root.s.bg
            ink: root.chosen ? root.s.accText : root.s.fg
            round: root.open || words.height > 130 ? 7 : 4.4
            tip: root.tail ? Qt.point(width - root.tail, -29) : null
        }
        Rectangle {
            visible: root.note.critical
            anchors { left: parent.left; leftMargin: 18; verticalCenter: parent.verticalCenter }
            width: 9; height: parent.height * 0.46
            color: root.s.accText
        }
        Area { anchors.fill: parent }
        // Who speaks, or the picture that came with it and the program at its corner.
        Item {
            x: 36
            anchors.verticalCenter: parent.verticalCenter
            width: 72; height: 72
            Rectangle {
                visible: image.status === Image.Ready
                anchors.fill: parent
                color: root.s.card
                border { width: 3; color: root.s.fg }
                Image { id: image; anchors { fill: parent; margins: 3 } source: root.note.picture; sourceSize: Qt.size(216, 216); fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
            }
            Sticker {
                readonly property bool small: image.status === Image.Ready
                x: small ? 46 : 8; y: x
                width: small ? 34 : 56; height: width
                s: root.s
                app: root.note.who
            }
        }
        Column {
            id: words
            x: 126
            anchors.verticalCenter: parent.verticalCenter
            width: card.width - x - 40
            spacing: 2
            Item {
                width: parent.width; height: 30
                Mono {
                    height: 30
                    width: parent.width - buttons.width - 10
                    verticalAlignment: Text.AlignVCenter
                    s: root.s
                    color: root.s.muted
                    font { pixelSize: 16; bold: true }
                    text: (root.dated ? "" : "// " + root.note.app.toLowerCase() + " · ") + (root.note.critical ? "urgent · " : "") + (root.dated ? Settings.time(root.note.at) : root.note.when)
                }
                Row {
                    id: buttons
                    anchors.right: parent.right
                    spacing: 8
                    Repeater {
                        model: [root.longer ? root.open ? "less" : "more" : "", "×"]
                        Key {
                            required property string modelData
                            visible: modelData
                            s: root.s
                            width: modelData === "×" ? 30 : implicitWidth; height: 30
                            size: modelData === "×" ? 28 : 13
                            border.width: 2
                            button: true
                            text: modelData
                            onClicked: if (modelData === "×") root.note.drop(); else root.open = !root.open
                        }
                    }
                }
            }
            Serif {
                id: title
                width: parent.width
                s: root.s
                font.pixelSize: 26
                maximumLineCount: root.open ? 8 : 1
                wrapMode: root.open ? Text.Wrap : Text.NoWrap
                text: root.note.title
            }
            Flickable {
                width: parent.width
                height: Math.min(contentHeight, 360)
                contentHeight: body.height
                clip: contentHeight > height
                interactive: clip
                boundsBehavior: Flickable.StopAtBounds
                Area { anchors.fill: parent }
                Serif {
                    id: body
                    width: parent.width
                    height: root.note.body ? implicitHeight : 0
                    s: root.s
                    color: root.s.muted
                    font.pixelSize: 20
                    elide: root.open ? Text.ElideNone : Text.ElideRight
                    maximumLineCount: root.open ? 1000 : 2
                    wrapMode: Text.Wrap
                    text: root.note.body
                }
            }
            Row {
                id: acts
                readonly property real most: Share.most(acts, parent.width)
                visible: root.note.actions.length > 0
                topPadding: 8
                spacing: 10
                Repeater {
                    model: root.note.actions
                    Key {
                        width: Math.min(implicitWidth, acts.most)
                        required property var modelData
                        required property int index
                        s: root.s
                        on: index === 0
                        text: modelData.text
                        button: true
                        onClicked: root.note.run(modelData.id)
                    }
                }
            }
        }
        NumberAnimation { id: back; target: card; property: "x"; to: 0; duration: 120; easing.type: Easing.OutQuad }
    }
}
