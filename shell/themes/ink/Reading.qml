import QtQuick
import Quickshell.Wayland
import qs.services
import "hair.js" as Red

// Under the list of the launcher: what is known about the entry that is chosen. A window shows itself, in the red hair.
Item {
    id: root
    required property var k
    property var entry: null
    property bool showing: false
    readonly property string kind: entry?.id.split(":")[0] ?? ""
    readonly property string rest: entry ? entry.id.slice(kind.length + 1) : ""
    readonly property var app: entry?.app ?? null
    readonly property var all: [].concat(...Windows.teams.map(team => team.windows.map(w => ({ team, w }))))
    readonly property var own: kind === "window" ? all.find(one => one.w.address === rest) ?? null : null
    readonly property int open: kind === "app" ? all.filter(one => { const other = Apps.of(one.w); return app?.emblem ? other.emblem === app.emblem : other.name === app?.name }).length : 0
    readonly property var game: kind === "game" ? Games.list.find(game => "game:" + game.run.join(" ") === entry.id) ?? null : null
    readonly property string clip: entry?.clip?.text ?? ""
    readonly property string picture: entry?.clip?.picture ?? ""
    // The owner's key for this app, if there is one: the last of "super + b".
    readonly property string letter: {
        if (kind !== "app" || !app) return "";
        return Binds.list.find(bind => bind.app && bind.app === app.emblem)?.keys.slice(8) ?? "";
    }
    readonly property string facts: {
        const o = own?.w.lastIpcObject ?? {};
        switch (kind) {
        case "window": return own ? [Windows.called(own.team), o.fullscreen ? "fullscreen" : o.floating ? "floats" : "tiled", o.size ? `${o.size[0]} × ${o.size[1]}` : ""].filter(Boolean).join(" · ") : "";
        case "app": return [open ? open + (open === 1 ? " window open" : " windows open") : "no window open", Command.used[entry.id] ? `started ${Command.used[entry.id]} times from here` : ""].filter(Boolean).join(" · ");
        case "game": return game ? [game.launcher, game.store, game.hours ? game.hours + " h played" : "not played yet", game.last ? Command.since(game.last) : ""].filter(Boolean).join(" · ") : "";
        case "clip": return (entry.clip?.pinned ? "pinned · " : "") + (picture ? "a picture" : `${clip.length} characters · ${clip.split("\n").length} lines`);
        }
        return "";
    }
    readonly property string words: !entry ? "" : ({ app: letter ? `Super and ${letter.toUpperCase()} opens it from anywhere.` : entry.note, file: Command.short(rest), project: Command.short(rest), key: entry.name, do: entry.note, clip: clip.slice(0, 2000) })[kind] ?? ""
    readonly property string verb: ({ window: "go to it", app: open ? "open a new window" : "start it", game: "play", project: "open it in the editor", file: "open it", clip: "copy it again", sum: "copy the result", web: "search the web" })[kind]
        ?? (kind !== "do" ? "" : !entry.ask ? "do it" : Command.armed === entry.id ? "yes, do it" : "asks once more")
    readonly property bool path: kind === "file" || kind === "project"
    visible: entry

    Mono { k: root.k; text: "// " + (({ do: "action", app: "program", key: "shortcut", clip: "copied", sum: "sum" })[root.kind] ?? root.kind); color: root.k.c.muted; font.pixelSize: 14 }
    Row {
        visible: root.verb
        anchors.right: parent.right
        spacing: 10
        Key { y: -3; k: root.k; on: true; text: "enter" }
        Mono { k: root.k; text: root.verb; font.pixelSize: 14 }
    }

    // The window itself, whole. Bitwarden is never captured.
    Item {
        id: room
        visible: root.kind === "window"
        y: 42
        width: parent.width; height: 250
        Rectangle {
            id: view
            readonly property size source: live.hasContent ? live.sourceSize : Qt.size(16, 9)
            readonly property real fit: Math.min((room.width - 24) / source.width, (room.height - 24) / source.height)
            anchors.centerIn: parent
            width: source.width * fit; height: source.height * fit
            color: root.k.dark.bg
            WindowView { id: live; anchors.fill: parent; w: root.own?.w ?? null; capture: root.showing }
            Emblem { visible: !live.hasContent; k: root.k; anchors.centerIn: parent; width: 90; height: 90; app: root.app ?? ({ emblem: "", name: " " }) }
        }
        Hair { anchors.fill: parent; thick: 3; path: Red.loop(view.x - 8, view.y - 8, view.x + view.width + 8, view.y + view.height + 8, 3, 8, null) }
    }
    Image { visible: root.picture; y: 72; width: parent.width; height: 320; fillMode: Image.PreserveAspectFit; horizontalAlignment: Image.AlignLeft; verticalAlignment: Image.AlignTop; source: root.picture; sourceSize.width: 840; asynchronous: true; cache: false }
    Column {
        y: root.kind === "window" ? 306 : 40
        width: parent.width
        spacing: 10
        Brush {
            k: root.k
            visible: root.kind !== "window" && root.kind !== "clip"
            width: parent.width
            text: !root.entry ? "" : ({ key: root.entry.note, sum: "= " + root.entry.name })[root.kind] ?? root.entry.name
            wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
            font.pixelSize: 34
        }
        Mono { k: root.k; visible: text; width: parent.width; text: root.kind === "window" ? root.own?.w.title ?? "" : ""; font.pixelSize: 16 }
        Mono { k: root.k; visible: text; width: parent.width; text: root.facts; color: root.k.c.muted; wrapMode: Text.Wrap; maximumLineCount: 2; font.pixelSize: 14 }
        Text {
            visible: root.words
            width: parent.width
            text: root.words
            textFormat: Text.PlainText
            wrapMode: root.path || root.kind === "clip" ? Text.WrapAnywhere : Text.Wrap
            maximumLineCount: root.kind === "clip" ? 12 : 5
            elide: Text.ElideRight
            color: root.k.c.fg
            lineHeight: 26; lineHeightMode: Text.FixedHeight
            font { family: root.path || root.kind === "clip" ? root.k.fonts.mono : root.k.fonts.display; pixelSize: root.path || root.kind === "clip" ? 15 : 18 }
        }
    }
}
