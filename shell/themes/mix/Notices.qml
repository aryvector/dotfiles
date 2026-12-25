import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services

// New notifications, one line each on a paper plate in the bar; the red line is the time that is left. The whole text is
// behind "new", where a click on a cut one leads.
Strip {
    id: root
    readonly property var note: Notifs.shown[0] ?? null
    readonly property int others: Notifs.shown.length - 1
    // Not beside the prompt for the password, and not while the list is open.
    readonly property bool wanted: !!note && !(Busy.on || !!Auth.flow || !!Busy.popout || Busy.looking)
    // Several take turns, so each has less time.
    readonly property int time: note ? Math.max(2000, note.time / (others + 1)) : 0
    property real rest: 1

    onWantedChanged: if (wanted) here()
    onNoteChanged: { rest = 1; line.x = 0 }
    visible: wanted
    WlrLayershell.namespace: "aryshell-notices"

    Timer {
        // Ten steps a second are enough for a line that gets shorter.
        interval: 100; repeat: true
        running: root.wanted && !root.note.critical && !hover.hovered
        onTriggered: { root.rest -= 100 / root.time; if (root.rest <= 0) Notifs.leave(root.note) }
    }

    Item {
        id: line
        width: root.room; height: 48
        opacity: 1 - x / (root.room * 0.6)
        HoverHandler { id: hover }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            drag { target: line; axis: Drag.XAxis; minimumX: 0 }
            property bool swiped: false
            onPressed: { back.stop(); swiped = false }
            onPositionChanged: if (drag.active) swiped = true
            onReleased: if (line.x > 130) root.note?.drop(); else back.start()
            onCanceled: back.start()
            onClicked: event => {
                if (swiped || !root.note) return;
                if (event.button === Qt.RightButton) return root.note.drop();
                if (root.note.answers) return root.note.run("default");
                if (words.truncated || words.more) Hyprland.dispatch('hl.dsp.event("aryshell notices")'); else root.note.drop();
            }
        }

        Rectangle { visible: root.note?.critical ?? false; width: 8; height: 48; color: root.red }
        Emblem {
            x: 14; y: 8
            t: root.t
            app: {
                const name = root.note?.app ?? "", known = Apps.known.find(k => k[0].test(name));
                return known ? { emblem: known[1], name: known[2] } : { emblem: "", name: name || "?", icon: DesktopEntries.heuristicLookup(name)?.icon ?? "" };
            }
        }
        Mono { id: app; t: root.t; x: 60; width: Math.min(implicitWidth, 220); anchors.verticalCenter: parent.verticalCenter; text: (root.note?.app ?? "").toLowerCase(); color: root.c.fg; font.bold: true }
        Serif {
            id: words
            readonly property bool more: root.note?.body.includes("\n") ?? false
            t: root.t
            anchors { left: app.right; leftMargin: 16; right: ends.left; rightMargin: 20; verticalCenter: parent.verticalCenter }
            maximumLineCount: 1
            text: root.note ? [root.note.title, root.note.body.replace(/\s+/g, " ").slice(0, 400)].filter(part => part).join(". ").replace(/([.!?:])\. /, "$1 ") : ""
            color: root.c.fg
        }
        Row {
            id: ends
            anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
            spacing: 12
            Mono { t: root.t; visible: root.others > 0; height: 26; verticalAlignment: Text.AlignVCenter; text: "+" + root.others; color: root.c.muted; font.pixelSize: 15 }
            Mono { t: root.t; visible: !root.note?.critical && !root.note?.actions.length && !hover.hovered; height: 26; verticalAlignment: Text.AlignVCenter; text: `closes in ${Math.ceil(root.rest * root.time / 1000)} s`; color: root.c.muted; font.pixelSize: 15 }
            Repeater {
                model: root.note?.actions ?? []
                Key { required property var modelData; t: root.t; c: root.c; keys: [modelData.text]; button: true; onClicked: root.note.run(modelData.id) }
            }
            Key { t: root.t; c: root.c; keys: ["×"]; button: true; onClicked: root.note.drop() }
        }
        NumberAnimation { id: back; target: line; property: "x"; to: 0; duration: 120; easing.type: Easing.OutQuad }
    }
    Rectangle { visible: !(root.note?.critical ?? true); anchors.bottom: parent.bottom; width: parent.width * Math.max(0, root.rest); height: 3; color: root.red }
}
