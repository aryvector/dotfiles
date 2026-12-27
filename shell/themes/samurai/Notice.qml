import QtQuick
import qs.core
import qs.services
import "../../services/share.js" as Share
import "kit.js" as Kit

// One notification. On the screen a slab that a red claw holds, red all over when it is critical; in the list (row) a leaning line.
// A click opens it and it stays in the list; the x, a right click or a push to the right takes it out.
Item {
    id: root
    required property var s
    required property var note
    property bool row: false
    property bool open: false
    property bool fresh: false            // it came since the list was last looked at
    readonly property bool longer: open || body.truncated || title.truncated
    readonly property bool chosen: Notifs.chosen === note
    readonly property bool red: note.critical && !row
    readonly property bool pictured: !!note.picture && cover.found
    readonly property color ink: red ? s.onRed : s.fg
    readonly property color quiet: red ? s.onRed2 : row ? s.muted : s.sub
    Component.onCompleted: fresh = !note.read
    height: card.height + (row ? 10 : 38)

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
        width: root.width
        height: Math.max(root.row ? 66 : root.pictured ? 172 : 142, words.height + (root.row ? 22 : 36))
        Draw {
            visible: !root.row
            anchors.fill: parent
            pad: 90
            on: [root.s, root.width, card.height, root.red, root.pictured]
            draw: (c, w, h) => {
                if (root.row) return;
                const C = Kit.C, s = root.s, red = root.red;
                Kit.claw(c, w + 30, -30, -66, 26, 56, -26);
                if (!red) Kit.claw(c, w + 6, h + 16, w * .52, h - 2, 30, 12);
                Kit.slab(c, [[30, 0], [w + 12, 0], [w + 12, h], [48, h], [-6, h - 42]], {
                    fill: red ? C.red : s.plate, hi: [[34, 3], [w + 6, 3]], hic: red ? "#ffd2c2" : C.red, line: red ? "#a52210" : s.hair,
                    tone: () => {
                        if (red) return Kit.poly(c, [[380, 0], [w + 12, 0], [w + 12, h], [330, h]], "#e0402a");
                        if (root.pictured) return Kit.poly(c, [[30, 0], [112, 0], [112 - h * .3, h], [-60, h]], s.plate2);
                        Kit.poly(c, [[30, 0], [112, 0], [112 - h * .3, h], [-60, h]], C.red); Kit.poly(c, [[98, 0], [112, 0], [112 - h * .3, h], [98 - h * .3, h]], C.red2);
                    }
                });
            }
        }
        Lean {
            visible: root.row
            anchors.fill: parent
            fill: root.chosen || over.containsMouse ? root.s.over : root.s.row
            edge: root.chosen ? root.s.acc : "transparent"
            Lean { width: 20; height: parent.height; fill: root.note.critical || root.fresh ? root.s.acc : root.s.rest }
        }
        Area { id: over; anchors.fill: parent; hoverEnabled: root.row }

        // ---- who says it
        Emblem { visible: root.row; x: 36; y: 16; width: 34; height: 34; s: root.s; app: root.note.who }
        Emblem { id: who; visible: !root.row && !root.red && !root.pictured && known; x: 26; y: card.height / 2 - 26; width: 48; height: 48; s: root.s; app: root.note.who; on: true }
        Image { id: flame; visible: root.red && status === Image.Ready; x: -26; y: 6; width: 150; height: 140; source: root.red ? Themes.pictures + "samurai/pieces/spirit-burning.png" : ""; sourceSize: Qt.size(300, 280); mipmap: true }
        Sign { visible: root.red ? !flame.visible : !root.row && !root.pictured && !who.known; x: 30; y: card.height / 2 - 24; width: 42; height: 42; name: "bell"; ink: root.red ? root.s.onRed : "#fdfcf8" }
        Sleeve { id: cover; visible: root.pictured; x: root.row ? 84 : 22; y: root.row ? 44 : 20; width: root.row ? 72 : 130; height: width; s: root.s; cover: root.note.picture }

        // ---- what it says. The lines go to the left as the slab does.
        Column {
            id: words
            readonly property real from: root.row ? 84 : root.pictured ? 166 : root.red ? 138 : 122
            x: from; y: root.row ? 10 : 18
            width: root.width - from - (root.row ? 16 : 22)
            spacing: root.row ? 2 : 7
            Item {
                visible: !root.row
                width: parent.width; height: 24
                Mono { x: 6; width: parent.width - 170; height: 24; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.red ? root.s.onRed2 : root.s.muted; font { pixelSize: 15; bold: root.red } text: Kit.whole(root.note.app) + (root.note.critical ? ", critical" : "") }
            }
            Mono {
                id: title
                width: parent.width - (root.row ? 100 : 0)
                s: root.s
                color: root.ink
                font { pixelSize: root.row ? 18 : 20; bold: true }
                maximumLineCount: root.open ? 8 : 1
                wrapMode: root.open ? Text.Wrap : Text.NoWrap
                text: root.note.title
            }
            Flickable {
                x: root.row ? root.pictured ? 84 : 0 : -4
                width: parent.width - x - (root.row && !root.open ? 60 : 0)
                height: Math.max(root.row && root.pictured ? 76 : 0, contentHeight > 360 ? 360 - 360 % (body.height / body.lineCount) : contentHeight)      // whole lines
                contentHeight: body.height
                clip: contentHeight > height
                interactive: clip
                boundsBehavior: Flickable.StopAtBounds
                Area { anchors.fill: parent }
                Mono {
                    id: body
                    width: parent.width
                    height: text ? implicitHeight : 0
                    s: root.s
                    color: root.quiet
                    font.pixelSize: root.row ? 15 : 16
                    lineHeight: 1.15
                    elide: root.open ? Text.ElideNone : Text.ElideRight
                    maximumLineCount: root.open ? 1000 : root.row ? 1 : 2
                    wrapMode: Text.Wrap
                    text: root.row ? [Kit.whole(root.note.app), root.note.body].filter(part => part).join(root.open ? "\n" : ": ") : root.note.body
                }
            }
            Row {
                id: buttons
                readonly property real most: Share.most(buttons, words.width - x)
                x: root.row ? root.pictured ? 84 : 0 : -8
                visible: root.note.actions.length > 0
                topPadding: 8; bottomPadding: 2
                spacing: 4
                Repeater {
                    model: root.note.actions
                    Btn {
                        required property var modelData
                        required property int index
                        width: Math.min(implicitWidth, buttons.most)
                        s: root.s
                        text: modelData.text
                        on: index === 0
                        onRed: root.red
                        onClicked: root.note.run(modelData.id)
                    }
                }
            }
        }
        Row {
            anchors { right: parent.right; rightMargin: root.row ? 16 : 20 }
            y: root.row ? 8 : 15
            spacing: 6
            Mono { height: 28; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.red ? root.s.onRed2 : root.s.muted; font { pixelSize: 15; bold: root.red } text: root.row ? Settings.time(root.note.at) : root.red ? "until closed" : root.note.when }
            Repeater {
                model: [root.longer ? "more" : "", "x"]
                Item {
                    id: button
                    required property string modelData
                    visible: !!modelData
                    width: 28; height: 28
                    Sign { anchors.centerIn: parent; width: 16; height: 16; rotation: button.modelData === "more" && root.open ? 180 : 0; name: button.modelData || "x"; ink: root.red ? root.s.onRed : at.containsMouse ? root.s.accText : root.s.fg }
                    MouseArea {
                        id: at
                        anchors { fill: parent; margins: -3 }
                        hoverEnabled: true
                        onClicked: if (button.modelData === "x") root.note.drop(); else root.open = !root.open
                    }
                }
            }
        }
        NumberAnimation { id: back; target: card; property: "x"; to: 0; duration: 120; easing.type: Easing.OutQuad }
    }
}
