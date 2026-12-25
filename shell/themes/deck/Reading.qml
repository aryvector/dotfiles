import QtQuick
import Quickshell.Wayland
import qs.services

// The right side of the launcher: what is known about the entry that is chosen. A window shows itself.
Item {
    id: root
    required property var k
    required property real unit
    property var entry: null
    property bool showing: false
    readonly property string kind: entry?.id.split(":")[0] ?? ""
    readonly property string rest: entry ? entry.id.slice(kind.length + 1) : ""
    readonly property var app: entry?.app ?? null
    readonly property var all: [].concat(...Windows.teams.map(team => team.windows.map(w => ({ team, w }))))
    readonly property var own: kind === "window" ? all.find(one => one.w.address === rest) ?? null : null
    readonly property var open: kind === "app" && entry ? all.filter(one => { const other = Apps.of(one.w); return app?.emblem ? other.emblem === app.emblem : other.name === app?.name }) : []
    readonly property var game: kind === "game" ? Games.list.find(game => "game:" + game.run.join(" ") === entry.id) ?? null : null
    readonly property string clip: kind === "clip" ? entry.clip?.text ?? "" : ""
    // The owner's key for this app, if there is one: the last of "super + b".
    readonly property string letter: {
        if (kind !== "app" || !app) return "";
        return Binds.list.find(bind => bind.app && bind.app === app.emblem)?.keys.slice(8) ?? "";
    }
    readonly property var facts: {
        const o = own?.w.lastIpcObject ?? {};
        switch (kind) {
        case "window": return own ? [["sector", own.team.mark + " " + own.team.name], ["state", o.fullscreen ? "fullscreen" : o.floating ? "floating" : "tiled"], ...o.size ? [["size", `${o.size[0]} × ${o.size[1]}`]] : []] : [];
        case "app": return [["windows", open.length || "none open"], ["from here", Command.used[entry.id] ? "started " + Command.used[entry.id] + " times" : "not started yet"]];
        case "game": return game ? [["launcher", game.launcher], ...game.store ? [["store", game.store]] : [], ["played", game.hours ? game.hours + " h" : "not yet"], ...game.last ? [["last", Command.since(game.last)]] : []] : [];
        case "clip": return entry.clip?.picture ? [] : [["characters", clip.length], ["lines", clip.split("\n").length]];
        }
        return [];
    }
    readonly property string words: !entry ? "" : ({ app: letter ? "" : entry.note, file: Command.short(rest), project: Command.short(rest), key: entry.name, do: entry.note })[kind] ?? ""
    readonly property string verb: ({ window: "go to it", app: open.length ? "open a new window" : "start it", game: "play", project: "open it in the editor", file: "open it", clip: "copy it again", sum: "copy the result" })[kind]
        ?? (kind !== "do" ? "" : !entry.ask ? "do it" : Command.armed === entry.id ? "yes, do it" : "asks once more")
    visible: entry

    Column {
        width: parent.width
        Row {
            spacing: 20
            Emblem { visible: root.app; width: 112; height: 112; k: root.k; on: true; app: root.app ?? ({ emblem: "", name: " " }) }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: root.app ? root.width - 132 : root.width
                spacing: 4
                Mono {
                    k: root.k
                    width: parent.width
                    text: !root.entry ? "" : ({ window: root.app?.name.toLowerCase(), clip: entry?.clip?.picture ? "a picture" : "copied text", key: root.entry.note, sum: "= " + root.entry.name })[root.kind] ?? (root.kind === "file" ? root.entry.name : root.entry.name.toLowerCase())
                    wrapMode: Text.Wrap; maximumLineCount: 2
                    font { pixelSize: 28; bold: true }
                }
                Mono { k: root.k; visible: text; width: parent.width; color: root.k.c.muted; text: ({ window: root.entry?.name === root.app?.name ? "" : root.entry?.name, app: "program", game: "game", project: "project", file: "file", do: "action", sum: Command.text.slice(1).trim() })[root.kind] ?? "" }
            }
        }

        // The window itself, whole. Bitwarden is never captured.
        Item {
            visible: root.kind === "window"
            width: parent.width; height: 268
            Item {
                id: room
                anchors { fill: parent; topMargin: 22; bottomMargin: 6; leftMargin: 6; rightMargin: 6 }
                WindowView {
                    id: view
                    readonly property size full: hasContent ? sourceSize : Qt.size(16, 10)
                    readonly property real fit: Math.min(room.width / full.width, room.height / full.height)
                    anchors.centerIn: parent
                    width: full.width * fit; height: full.height * fit
                    w: root.own?.w ?? null; capture: root.showing
                    Rectangle { visible: !view.hasContent; anchors.fill: parent; color: root.k.c.card; Mono { k: root.k; anchors.centerIn: parent; color: root.k.c.muted; text: root.app?.emblem === "bitwarden" ? "never shown" : "" } }
                    Bracket { anchors { fill: parent; margins: -6 } ink: root.k.c.acc; arm: 22; thick: 3 }
                }
            }
        }

        Item { width: 1; height: 16; visible: root.facts.length }
        Repeater {
            model: root.facts
            Item {
                required property var modelData
                width: root.width; height: 40
                Mono { k: root.k; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData[0]; color: root.k.c.muted }
                Mono { k: root.k; anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: Math.min(implicitWidth, 270); text: parent.modelData[1]; font { pixelSize: 16; bold: true } }
                Dash { k: root.k; y: 39; width: parent.width }
            }
        }

        // What was copied, as it was copied.
        Image { visible: root.kind === "clip" && status === Image.Ready; width: parent.width; height: Math.min(380, width * implicitHeight / Math.max(1, implicitWidth)); fillMode: Image.PreserveAspectFit; source: root.kind === "clip" ? root.entry.clip?.picture ?? "" : ""; sourceSize.width: 806; asynchronous: true; cache: false }
        Rectangle {
            visible: root.kind === "clip" && !root.entry.clip?.picture
            width: parent.width; height: Math.min(300, text.implicitHeight + 28)
            color: root.k.c.card
            border { width: 1; color: root.k.c.line }
            Mono { id: text; k: root.k; x: 14; y: 14; width: parent.width - 28; text: root.clip.slice(0, 2000); wrapMode: Text.Wrap; maximumLineCount: 13; font.pixelSize: 15 }
        }

        component Section: Mono { k: root.k; topPadding: 24; bottomPadding: 10; color: root.k.c.muted; font { pixelSize: 14; letterSpacing: 1.12 } }
        Section { visible: root.words; text: ({ app: "// what it is", do: "// what it does", key: "// what it does" })[root.kind] ?? "// where it is" }
        Text {
            readonly property bool path: root.kind === "file" || root.kind === "project"
            visible: root.words
            width: parent.width
            text: root.words
            textFormat: Text.PlainText
            wrapMode: path ? Text.WrapAnywhere : Text.Wrap
            maximumLineCount: 5
            elide: Text.ElideRight
            color: root.k.c.fg
            font { family: path ? root.k.fonts.mono : root.k.fonts.serif; pixelSize: path ? 15 : 18 }
        }

        Section { visible: root.verb; text: "// action" }
        Row {
            visible: root.verb
            spacing: 14
            Key { k: root.k; on: true; text: "enter" }
            Mono { k: root.k; anchors.verticalCenter: parent.verticalCenter; text: root.verb; font.pixelSize: 16 }
        }

        Section { visible: root.letter; text: "// its key" }
        Text {
            visible: root.letter
            width: parent.width
            text: `Hold <b>super</b> and press <b>${root.letter}</b> from anywhere. The launcher is only needed when you forget.`
            textFormat: Text.StyledText
            wrapMode: Text.Wrap
            color: root.k.c.fg
            font { family: root.k.fonts.serif; pixelSize: 18 }
        }
    }
}
