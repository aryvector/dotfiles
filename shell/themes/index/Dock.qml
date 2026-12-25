import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.services
import "words.js" as Words

// The taskbar: the apps, what is open of them, and the shelf with every window for the mouse.
Rectangle {
    id: root
    required property var s
    property var bar: null           // its window; without one it is only a picture
    readonly property var front: Windows.frontOn(bar?.screen?.name)
    readonly property int count: Windows.teams.reduce((sum, team) => sum + team.windows.length, 0)
    property var hovered: null
    color: s.bg

    readonly property var order: ["brave", "kitty", "dolphin", "code", "claude", "editor", "mpv", "steam", "heroic", "obs", "blender", "bitwarden"]
    readonly property var apps: {     // what is installed of those, then every other app with a window
        const all = {};
        for (const emblem of order) { const entry = Command.apps.find(a => a.app.emblem === emblem); if (entry) all[emblem] = { app: entry.app, entry, windows: [] } }
        for (const team of Windows.teams) for (const w of team.windows) {
            const app = Apps.of(w), key = app.emblem || app.name;
            all[key] = all[key] ?? { app, entry: null, windows: [] };
            all[key].windows.push(w);
        }
        return all;
    }
    function byAge(item) { return [...item.windows].sort((a, b) => Windows.age(a) - Windows.age(b)) }
    function last(item) { return byAge(item)[0] ?? null }      // the window that was used last
    function press(item) {
        const list = byAge(item);
        if (!list.length) return Command.run(item.entry);
        // In front already: the one of them that was used longest ago, so that pressing goes round.
        const w = list.includes(front) ? list[list.length - 1] : list[0];
        Windows.go(w);
    }

    Rectangle { width: parent.width; height: 2; color: root.s.fg }
    Row {
        x: 24; y: 8
        spacing: 8
        Rectangle {
            width: 40; height: 40
            color: start.containsMouse ? Qt.alpha(root.s.acc, 0.12) : "transparent"
            border { width: 1; color: root.s.acc }
            Mono { anchors.centerIn: parent; s: root.s; color: root.s.accText; font.bold: true; text: "_" }
            MouseArea { id: start; anchors.fill: parent; enabled: !!root.bar; hoverEnabled: true; onClicked: Hyprland.dispatch('hl.dsp.event("aryshell command")') }
        }
        Item { width: 6; height: 1 }
        Repeater {
            model: ScriptModel { values: Object.keys(root.apps).slice(0, 20) }
            Tile {
                id: tile
                required property string modelData
                readonly property var item: root.apps[modelData] ?? { app: { emblem: "", name: " " }, windows: [] }
                s: root.s
                app: item.app
                on: item.windows.includes(root.front)
                Rectangle { visible: tile.item.windows.length > 0; y: 46; width: parent.width; height: 2; color: tile.on ? root.s.acc : root.s.fg }
                MouseArea {
                    anchors { fill: parent; topMargin: -6; bottomMargin: -8; leftMargin: -4; rightMargin: -4 }
                    enabled: !!root.bar
                    hoverEnabled: true
                    onEntered: root.hovered = tile
                    onExited: if (root.hovered === tile) root.hovered = null
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    onClicked: event => {
                        if (event.button === Qt.LeftButton) return root.press(tile.item);
                        const w = root.last(tile.item);
                        if (!w) return;
                        if (event.button === Qt.MiddleButton) return Windows.close(w);
                        const same = menu.visible && menu.w === w;
                        menu.visible = false;
                        if (same) return;
                        menu.w = w;
                        menu.toggle(tile);
                    }
                }
            }
        }
        Item { width: 12; height: 1 }
        Rectangle {
            id: all
            width: many.implicitWidth + 28; height: 40
            color: shelfOver.containsMouse && root.count ? Qt.alpha(root.s.acc, 0.12) : "transparent"
            border { width: 1; color: root.s.line }
            Mono {
                id: many
                anchors.centerIn: parent
                s: root.s
                color: root.count ? root.s.fg : root.s.muted
                textFormat: Text.StyledText
                text: root.count ? `${root.count} ${root.count === 1 ? "window" : "windows"} <font color="${root.s.accText}">▴</font>` : "no windows"
            }
            MouseArea { id: shelfOver; anchors.fill: parent; enabled: !!root.bar && root.count > 0; hoverEnabled: true; onClicked: { Hyprland.refreshToplevels(); shelf.toggle(all) } }
        }
    }
    Row {
        anchors { right: parent.right; rightMargin: 24 }
        y: 8; height: 40
        spacing: 8
        component Word: Mono { height: 40; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted }
        Word { visible: !!root.hovered; color: root.s.fg; text: root.hovered?.item.app.name.toLowerCase() ?? "" }
        Word { visible: !!root.hovered; text: { const n = root.hovered?.item.windows.length ?? 0; return n ? `· ${n} open` : "· not open" } }
        Word { visible: !root.hovered && !!root.bar; text: "hold" }
        Key { visible: !root.hovered; anchors.verticalCenter: parent.verticalCenter; s: root.s; text: "super" }
        Key { visible: !root.hovered && !!root.bar; anchors.verticalCenter: parent.verticalCenter; s: root.s; text: "tab" }
        Word { visible: !root.hovered; text: root.bar ? "to see every window · up " + uptime.span : "held · by mouse: click “windows” in this bar" }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    FileView {
        id: uptime
        path: "/proc/stat"
        blockLoading: true
        readonly property real since: 1000 * Number(/^btime (\d+)/m.exec(text())?.[1] ?? 0)
        readonly property string span: {
            const minutes = Math.max(0, Math.floor((clock.date - since) / 60000)), hours = Math.floor(minutes / 60), two = n => String(n).padStart(2, "0");
            return hours > 23 ? `${Math.floor(hours / 24)} d ${two(hours % 24)} h` : hours ? `${hours} h ${two(minutes % 60)} min` : minutes + " min";
        }
    }

    // What can be done with a window: the right button on its icon.
    Popout {
        id: menu
        property var w: null
        s: root.s
        bar: root.bar
        below: true
        wide: 400
        crumbs: menu.w ? Words.crumbs(Apps.of(menu.w), Apps.title(menu.w)) : []
        onVisibleChanged: if (!visible) w = null
        onWChanged: if (!w) visible = false
        Column {
            width: parent.width
            Repeater {
                model: Windows.choices(menu.w)
                Rectangle {
                    id: choice
                    required property var modelData
                    width: parent.width; height: 42
                    color: pick.containsMouse ? Qt.alpha(root.s.acc, 0.12) : "transparent"
                    Mono { x: 18; height: 41; verticalAlignment: Text.AlignVCenter; s: root.s; color: pick.containsMouse ? root.s.accText : root.s.fg; text: choice.modelData.name }
                    Dash { anchors.bottom: parent.bottom; width: parent.width; ink: root.s.line }
                    MouseArea { id: pick; anchors.fill: parent; hoverEnabled: true; onClicked: { menu.visible = false; choice.modelData.run() } }
                }
            }
        }
    }

    // The shelf of the overview, for the mouse.
    Popout {
        id: shelf
        s: root.s
        bar: root.bar
        below: true
        wide: Math.min(2512, room - 48)
        crumbs: [Quickshell.env("USER"), "windows"]
        Shelf {
            width: parent.width; height: 276
            s: root.s
            capture: shelf.visible
            hint: "click to go there · esc to stay"
            onPicked: w => { shelf.visible = false; Windows.go(w) }
            onEntered: index => { const team = Windows.teams[index]; shelf.visible = false; Windows.enter(team) }
        }
    }
}
