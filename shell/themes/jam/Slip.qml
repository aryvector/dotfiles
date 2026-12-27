import QtQuick
import qs.core
import qs.services
import "../../services/share.js" as Share

// A notification. One that can be answered pops up as a slice of toast with a rabbit, one that only tells something is a card,
// and in the list both are a line. A click opens a long one, then does what it offers; it stays in the list. The x or a pull to
// the right takes it out.
Item {
    id: root
    required property var t
    required property var note
    property bool fresh: false       // it has just come: not in the list
    property bool chosen: false      // by the keys, in the list
    property bool open: false
    readonly property bool toast: fresh && (note.actions.length > 0 || note.answers)
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property bool longer: open || body.truncated || title.truncated
    readonly property color ink: toast ? c.onToast : c.fg
    readonly property color faint: toast ? c.onToastSub : c.muted
    readonly property real edge: toast ? 64 : 26        // of what is written, from the right
    readonly property real wide: fresh ? 556 : 548

    width: fresh ? 600 : 552
    height: card.height + (fresh ? 18 : 6)

    Item {
        id: card
        x: root.fresh ? 30 : 2
        width: root.wide
        height: root.toast ? Math.max(270, words.y + words.height + (buttons.visible ? 72 : 0) + 62) : Math.max(root.fresh ? 124 : 92, words.y + words.height + (buttons.visible ? 58 : 0) + (root.fresh ? 28 : 18))
        // It pops up like toast.
        NumberAnimation on y { running: root.fresh && Look.motion !== "none"; from: 70; to: 0; duration: 240; easing.type: Easing.OutBack }
        NumberAnimation on opacity { running: root.fresh && Look.motion !== "none"; from: 0; to: 1; duration: 90 }

        Loader { anchors.fill: parent; active: root.toast; sourceComponent: Toast { t: root.t; c: root.c; light: Look.light; edge: root.note.critical ? root.c.acc : root.c.line } }
        Loader { anchors.fill: parent; active: root.fresh && !root.toast; sourceComponent: Paper { c: root.c; seed: 71; edge: root.note.critical ? root.c.acc : root.c.line } }
        Rectangle { visible: !root.fresh; anchors.fill: parent; radius: 22; color: root.chosen ? root.c.raised : root.c.card; border { width: root.chosen ? 5 : 3; color: root.chosen || root.note.critical ? root.c.acc : root.c.line } }

        MouseArea {
            id: area
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            readonly property real home: root.fresh ? 30 : 2
            drag { target: card; axis: Drag.XAxis; minimumX: home; filterChildren: true }
            property bool swiped: false
            onPressed: { back.stop(); swiped = false }
            onPositionChanged: if (drag.active) swiped = true
            onReleased: if (card.x > 170) root.note.drop(); else back.start()
            onCanceled: back.start()
            onClicked: event => {
                if (swiped) return;
                if (event.button === Qt.RightButton) return root.note.drop();
                if (root.longer && !root.open) root.open = true; else if (root.note.answers || !root.longer) root.note.click(); else root.open = false;
            }

            // The program, or what was sent along with the program on its corner.
            Emblem { visible: !picture.visible; x: root.toast ? 58 : 22; y: root.toast ? 66 : root.fresh ? 34 : 20; width: root.fresh ? 60 : 46; height: width; t: root.t; app: root.note.who }
            Image {
                id: picture
                visible: status === Image.Ready
                x: root.toast ? 56 : 20; y: root.toast ? 64 : root.fresh ? 30 : 18
                width: root.fresh ? 68 : 52; height: width
                source: root.note.picture
                sourceSize.width: 136
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                Rectangle { anchors { fill: parent; margins: -3 } radius: 6; color: "transparent"; border { width: 4; color: root.c.line } }
                Emblem { x: parent.width - 22; y: parent.height - 22; width: 32; height: 32; t: root.t; app: root.note.who }
            }
            Column {
                id: words
                x: root.toast ? 146 : root.fresh ? 104 : 86; y: root.toast ? 62 : root.fresh ? 26 : 14
                width: root.wide - x - root.edge
                spacing: 3
                Item {
                    width: parent.width; height: 34
                    Word { t: root.t; width: parent.width - told.width - 52; anchors.verticalCenter: parent.verticalCenter; text: root.note.app.toLowerCase(); color: root.faint; font.pixelSize: 18 }
                    Word { id: told; t: root.t; anchors { right: parent.right; rightMargin: 42; verticalCenter: parent.verticalCenter } text: root.note.when; color: root.faint; font.pixelSize: 18 }
                }
                Big {
                    id: title
                    t: root.t
                    width: parent.width
                    text: root.note.title
                    color: root.ink
                    maximumLineCount: root.open ? 6 : 1
                    wrapMode: root.open ? Text.Wrap : Text.NoWrap
                    font.pixelSize: root.toast ? 34 : root.fresh ? 28 : 24
                }
                Flickable {
                    visible: !!root.note.body
                    width: parent.width
                    height: Math.min(contentHeight, 364)
                    contentHeight: body.height
                    clip: contentHeight > height
                    interactive: clip
                    enabled: clip           // else it keeps a click on the text for itself
                    boundsBehavior: Flickable.StopAtBounds
                    Word {
                        id: body
                        t: root.t
                        width: parent.width
                        text: root.note.body
                        color: root.ink
                        elide: root.open ? Text.ElideNone : Text.ElideRight
                        maximumLineCount: root.open ? 1000 : 2
                        wrapMode: Text.Wrap
                        lineHeight: 1.12
                        font.pixelSize: root.toast ? 24 : 20
                    }
                }
                Word { t: root.t; visible: root.longer; text: root.open ? "less" : "more"; color: root.toast ? root.ink : root.c.accText; font { pixelSize: 18; underline: true } }
            }
        }
        Row {
            id: buttons
            visible: root.note.actions.length > 0
            x: words.x
            anchors { bottom: parent.bottom; bottomMargin: root.toast ? 60 : 18 }
            spacing: 10
            readonly property real most: Share.most(buttons, words.width)
            Repeater {
                model: root.note.actions
                Push { required property var modelData; required property int index; t: root.t; c: root.c; text: modelData.text.toLowerCase(); on: index === 0; most: Math.min(150, buttons.most - 34); onClicked: root.note.run(modelData.id) }
            }
        }
        Rectangle {
            x: root.wide - root.edge - 34; y: words.y - 2
            width: 36; height: 36; radius: 18
            color: away.containsMouse ? root.c.acc : root.c.card
            border { width: 3; color: root.c.line }
            Sign { anchors.centerIn: parent; name: "x"; size: 19; thick: 3.4; color: away.containsMouse ? root.c.onAcc : root.c.fg }
            MouseArea { id: away; anchors { fill: parent; margins: -5 } hoverEnabled: true; onClicked: root.note.drop() }
        }
        Art { visible: root.toast; t: root.t; night: !Look.light; name: root.toast ? "bun" : ""; x: own ? 10 : -30; anchors { bottom: parent.bottom; bottomMargin: own ? 26 : 8 } width: own ? 88 : 140; mirror: true }
        NumberAnimation { id: back; target: card; property: "x"; to: area.home; duration: 120; easing.type: Easing.OutQuad }
    }
}
