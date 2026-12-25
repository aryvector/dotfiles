pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// Windows in the order they were last used, and the workspaces that exist as teams.
Singleton {
    id: root

    readonly property var names: ["home", "work", "play", "media", "misc"]
    // Quickshell learns the focused window from the first focus change; until then ask Hyprland's own history.
    readonly property var active: Hyprland.activeToplevel
        ?? (recent.length ? null : Hyprland.toplevels.values.find(w => w.lastIpcObject.focusHistoryID === 0) ?? null)
    property var recent: []   // addresses, last used first

    onActiveChanged: if (Hyprland.activeToplevel) recent = [active.address, ...recent.filter(a => a !== active.address)].slice(0, 200)

    // The window in front. Hyprland still names the last one after a switch to an empty workspace: there it is not where we are.
    readonly property var front: active && (active.workspace === Hyprland.focusedWorkspace || active.workspace?.name.startsWith("special:")) ? active : null

    // Windows not focused since the shell started keep the order Hyprland gave them.
    function age(w) {
        const i = recent.indexOf(w.address);
        return i >= 0 ? i : 1000 + (w.lastIpcObject.focusHistoryID ?? 1000);
    }

    // Hyprland numbers only the numbered workspaces: a named or special one arrives as -1, and so does "1" when a window
    // names it first. So a numbered one is known by its number and every other by a negative number made of its name.
    function idOf(space) {
        if (!space) return 0;
        if (space.id > 0) return space.id;
        if (/^\d+$/.test(space.name)) return Number(space.name);
        return -2 - [...space.name].reduce((n, letter) => (n * 31 + letter.codePointAt(0)) % 1000000007, 7);
    }
    // How a workspace is called: only a numbered one is known by that number.
    function label(id) { return id > 0 ? String(id) : teams.find(team => team.id === id)?.name ?? "" }
    readonly property var teams: {
        const spaces = Hyprland.workspaces.values, windows = Hyprland.toplevels.values;
        return spaces.map(space => ({ space, id: idOf(space) })).sort((a, b) => (a.id < 0) - (b.id < 0) || (a.id < 0 ? a.space.name.localeCompare(b.space.name) : a.id - b.id)).map(({ space, id }) => {
            const given = space.name.replace("special:", "");
            const name = given && given !== String(id) ? given : names[id - 1] ?? "team " + id;
            return {
                id, name,
                mark: id > 0 ? String(id) : name[0],
                to: id > 0 ? String(id) : space.name.startsWith("special:") ? space.name : "name:" + space.name,
                windows: windows.filter(w => idOf(w.workspace) === id).sort((a, b) => age(a) - age(b))
            };
        });
    }
    // A window that closes in the middle of a picture can cost the shell its connection to Hyprland. So the pictures stand
    // still first (WindowView), then it is closed. It may ask before it goes: then its picture comes back.
    property string closing: ""     // its address
    function close(w) { if (!w) return; closing = w.address; shut.restart(); settled.restart() }
    Timer { id: shut; interval: 120; onTriggered: Hyprland.dispatch(`hl.dsp.window.close({ window = "address:0x${root.closing}" })`) }
    Timer { id: settled; interval: 800; onTriggered: root.closing = "" }
    // Windows often close together: a program that ends, or a workspace that is cleared. Then every list is made anew, and with
    // it the pictures of windows that are about to go too. So no new picture is asked for until none has gone for a moment.
    readonly property bool calm: !closing && !falling
    property bool falling: false    // not hush.running: that is false for an instant in every restart
    Timer { id: hush; interval: 150; onTriggered: root.falling = false }
    function fell() { falling = true; hush.restart() }
    // Whichever says it first: the list of Wayland, that of Hyprland, or its event.
    Connections { target: ToplevelManager.toplevels; function onObjectRemovedPre() { root.fell() } }
    Connections { target: Hyprland.toplevels; function onObjectRemovedPre() { root.fell() } }
    readonly property int fresh: { let n = 1; while (teams.some(team => team.id === n)) n++; return n }      // the first number that is free
    // `to` is that of a team, or `fresh`.
    function send(w, to) { Hyprland.dispatch(`hl.dsp.window.move({ workspace = ${JSON.stringify(String(to))}, window = "address:0x${w.address}", follow = false })`) }
    function enter(team) { Hyprland.dispatch(`hl.dsp.focus({ workspace = ${JSON.stringify(team.to)} })`) }
    // Names of the screens that show no window at all. What only the empty desktop needs runs only while there is one.
    readonly property var bare: Hyprland.monitors.values.filter(m => m.activeWorkspace
        && !(special[m.name] ?? m.lastIpcObject.specialWorkspace?.name)
        && !Hyprland.toplevels.values.some(w => w.workspace === m.activeWorkspace)).map(m => m.name)
    property var special: ({})      // screen name: the special workspace on it, "" for none
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "closewindow") root.fell();
            if (event.name !== "activespecial") return;
            const [space, screen] = event.parse(2);
            root.special = Object.assign({}, root.special, { [screen]: space });
        }
    }
    readonly property int current: teams.findIndex(s => s.id === idOf(Hyprland.focusedWorkspace))
}
