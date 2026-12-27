import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "kit.js" as Kit
import "skin.js" as Skin

// "control": what is changed from day to day. Super+X or the gear in the bar opens it; Esc or a click elsewhere closes it. On an empty
// desktop her scabbard lies across its corner. What is behind a line opens beside it. Beside the launcher it stands as a guest, see
// themes/README.md.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var s: Skin.of(t, Look.light)
    readonly property real unit: screen.height / 1440
    readonly property real wide: screen.width / unit
    readonly property bool guest: Busy.sheet !== "config"
    readonly property bool bare: !guest && Windows.bare.includes(screen.name)
    property string drawer: ""           // Networks, Devices, Mixer or Pending
    property real drawerY: 0
    property string named: ""            // what the sign under the pointer does
    property real openedAt: Date.now()
    function percent(load, heat) { return Math.round(load) + " %" + (isNaN(heat) ? "" : "  " + Math.round(heat) + "°") }
    readonly property var facts: [["cpu", Stats.cpu / 100, percent(Stats.cpu, Stats.cpuHeat)], ["gpu", Stats.gpu / 100, percent(Stats.gpu, Stats.gpuHeat)],
        ["memory", Stats.memory / Math.max(1, Stats.memoryAll), Stats.memory.toFixed(1) + " gb"], ["disk", Stats.disk / Math.max(1, Stats.diskAll), Math.round(100 * Stats.disk / Math.max(1, Stats.diskAll)) + " %"]].filter(fact => !isNaN(fact[1]))

    function more(name, item) {
        if (guest) return Busy.toggle("config");
        drawerY = item.mapToItem(sheet, 0, 0).y;
        drawer = drawer === name ? "" : name;
    }
    function leave() { if (Busy.sheet === "config") Busy.sheet = "" }      // not the one that comes after it
    Component.onCompleted: if (guest) Busy.guest = root; else { Updates.look(); Brightness.look(); if (Busy.part === "updates" && Updates.list.length) Qt.callLater(() => root.more("Pending", news)) }
    Component.onDestruction: if (Busy.guest === root) Busy.guest = null
    // A question needs the keys: then it opens alone.
    Connections { target: Switches; function onAskChanged() { if (Switches.ask && root.guest) Busy.toggle("config") } }
    mask: guest ? place : null
    Region { id: place; x: Math.round((root.wide - 620) * root.unit); width: Math.round(620 * root.unit); height: root.height }

    screen: bar.screen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins.top: 42 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: guest ? WlrKeyboardFocus.None : WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-panel"
    // In the place of the launcher: the end of its grab can end this one too, just after it began.
    HyprlandFocusGrab { id: grab; active: !root.guest; windows: [root, root.bar]; onCleared: if (Date.now() - root.openedAt < 300) again.start(); else root.leave() }
    Timer { id: again; interval: 50; onTriggered: grab.active = true }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "config" } }

    MouseArea { anchors.fill: parent; onClicked: root.leave() }

    Item {
        id: sheet
        y: -42 * root.unit               // in here everything counts from the top of the screen
        width: root.wide
        height: 1440
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => {
            event.accepted = true;
            if (Switches.ask) {
                if (event.key === Qt.Key_Y) Switches.answer(true);
                else if (event.key === Qt.Key_Escape || event.key === Qt.Key_N) Switches.answer(false);
            } else if (event.key === Qt.Key_Escape) root.drawer ? root.drawer = "" : root.leave();
            else if (event.key === Qt.Key_Space) Pomodoro.toggle();
            else if (event.key === Qt.Key_R) Pomodoro.reset();
            else if (event.key === Qt.Key_U && Updates.list.length) Updates.install();
            else event.accepted = false;
        }

        Item {
            id: page
            x: root.wide - 620; width: 620; height: 1440
            MouseArea { x: 10; y: 52; width: parent.width - 10; height: parent.height - 52 }    // a click beside a button is not a click elsewhere
            Draw {
                anchors.fill: parent
                pad: 110
                on: root.s
                draw: c => {
                    const s = root.s;
                    Kit.claw(c, 660, 1330, -90, 1290, 90, 60); Kit.claw(c, 30, 1000, -96, 560, 70, 30); Kit.claw(c, 80, 620, -64, 210, 56, -34, Kit.SEAS); Kit.claw(c, 650, 40, -60, 112, 60, -24);
                    Kit.sheet(c, [[40, 86], [640, 86], [640, 1452], [300, 1452], [236, 1400], [20, 1236], [-6, 1130], [14, 700], [-14, 640], [8, 560], [0, 240]], s.sheet, () => {
                        Kit.path(c, "M640 86V1452H470C520 1180 380 1010 470 760C540 540 430 330 500 86Z", s.sheet2);
                        Kit.path(c, "M640 86V640C580 520 620 330 530 86Z", s.sheet3);
                    });
                }
            }
            Big { s: root.s; end: 592; base: 152; font { pixelSize: 44; letterSpacing: 0.6 } text: "control" }
            Mono { s: root.s; end: 592; base: 180; width: Math.min(implicitWidth, 470); color: Switches.said ? root.s.gold : root.s.muted; font.pixelSize: 15; text: Switches.said.slice(0, 54) || Settings.date(clock.date, "ddd d MMM").toLowerCase() + ", " + Settings.time(clock.date) }
            SystemClock { id: clock; precision: SystemClock.Minutes }
            Spirit { id: spirit; x: -154; y: 52; scale: 0.6; transformOrigin: Item.TopLeft }

            Column {
                id: lines
                x: 34; y: 206
                width: 558
                spacing: 12
                Grid {
                    id: tiles
                    columns: 2
                    columnSpacing: 12; rowSpacing: 10
                    readonly property var all: Switches.here.filter(one => one.name !== "light")
                    readonly property real tall: Math.ceil((all.length + (Switches.profiles.length ? 1 : 0)) / 2) > 3 ? 62 : 70
                    Repeater {
                        model: tiles.all
                        Tile {
                            id: tile
                            required property var modelData
                            readonly property string behind: ({ ethernet: "Networks", wifi: "Networks", vpn: "Networks", bluetooth: "Devices" })[modelData.name] ?? ""
                            width: (lines.width - 12) / 2; height: tiles.tall
                            s: root.s; one: modelData
                            opens: behind !== ""
                            onMore: root.more(behind, tile)
                        }
                    }
                    // One press, one step on.
                    Tile {
                        visible: Switches.profiles.length > 0
                        width: (lines.width - 12) / 2; height: tiles.tall
                        s: root.s
                        one: ({ name: "power", label: "power profile", detail: Switches.profile, on: false })
                        act: () => { const all = Switches.profiles; Switches.setProfile(all[(all.findIndex(p => p.name === Switches.profile) + 1) % all.length].name) }
                    }
                }
                Item {
                    id: sound
                    width: parent.width; height: 118
                    Sign { y: 6; name: Audio.muted ? "mute" : "vol"; ink: Audio.muted ? root.s.alarm : root.s.fg; MouseArea { anchors { fill: parent; margins: -8 } onClicked: Audio.mute() } }
                    Mono { id: speaker; x: 44; base: 24; width: Math.min(implicitWidth, 300); s: root.s; font.bold: true; text: Audio.name(Audio.speaker) || "no output" }
                    Mono {
                        x: speaker.x + speaker.width + 12; base: 24
                        s: root.s
                        color: at.containsMouse ? root.s.fg : root.s.gold
                        font.pixelSize: 15
                        text: "change"
                        MouseArea { id: at; anchors { fill: parent; margins: -10 } hoverEnabled: true; onClicked: root.more("Mixer", sound) }
                    }
                    Big { end: 558; base: 40; s: root.s; color: Audio.muted ? root.s.muted : root.s.fg; font.pixelSize: 44; text: Audio.muted ? "off" : Audio.volume }
                    Blade { y: 40; width: parent.width; s: root.s }
                }
                Item {
                    visible: Switches.tools.includes("ddcutil") && (!root.guest || Brightness.here)
                    width: parent.width; height: 54
                    Sign { y: 24; name: "sun"; ink: root.s.fg }
                    Slide { x: 44; width: parent.width - 44; s: root.s; name: "brightness"; usable: !Brightness.note; value: Brightness.value; says: Brightness.note || Math.round(100 * value) + " %"; onMoved: value => Brightness.put(value) }
                }
                Item {
                    visible: !!Audio.microphone
                    width: parent.width; height: 54
                    Sign { y: 24; name: "mic"; ink: Audio.deaf ? root.s.alarm : root.s.fg; MouseArea { anchors { fill: parent; margins: -8 } onClicked: Audio.microphone.audio.muted = !Audio.microphone.audio.muted } }
                    Slide { x: 44; width: parent.width - 44; s: root.s; name: "microphone"; dim: Audio.deaf; value: Audio.microphone?.audio?.volume ?? 0; says: Audio.deaf ? "off" : Math.round(100 * value) + " %"; onMoved: value => { Audio.microphone.audio.volume = value; Audio.microphone.audio.muted = false } }
                }
                Column {
                    width: parent.width
                    Head { width: parent.width; s: root.s; text: "machine"; note: spirit.mood }
                    Grid {
                        columns: 2
                        columnSpacing: 28; rowSpacing: 12
                        Repeater {
                            model: root.facts.length
                            Meter {
                                required property int index
                                readonly property var fact: root.facts[index] ?? root.facts[0]
                                width: (lines.width - 28) / 2
                                s: root.s
                                name: fact[0]; value: fact[1]; says: fact[2]
                                ink: index || spirit.mood === "calm" ? root.s.sea : spirit.mood === "awake" ? root.s.fg : root.s.acc
                            }
                        }
                    }
                }
                // The song and the timer: a sign, two lines, its keys at the right.
                component Fact: Item {
                    id: fact
                    property string sign
                    property string text
                    property string note
                    property bool dim: false
                    default property alias keys: keys.data
                    width: lines.width; height: 48
                    Sign { y: 12; name: fact.sign; ink: fact.dim ? root.s.muted : root.s.accText }
                    Mono { x: 44; base: 20; width: keys.x - 58; s: root.s; color: fact.dim ? root.s.sub : root.s.fg; font.bold: true; text: fact.text }
                    Mono { x: 44; base: 42; width: keys.x - 58; s: root.s; color: root.s.muted; font.pixelSize: 15; text: fact.note }
                    Row { id: keys; anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 2 }
                }
                Row { clip: true; width: parent.width; height: 2; spacing: 7; Repeater { model: 31; Rectangle { width: 11; height: 2; color: root.s.hair } } }
                Fact {
                    visible: Media.here
                    sign: "note"; dim: !Media.playing
                    text: Media.title; note: [Media.artist, Media.time].filter(part => part).join("  ")
                    Btn { s: root.s; visible: Media.canPrevious; sign: "prev"; onClicked: Media.previous() }
                    Btn { s: root.s; on: true; sign: Media.playing ? "pause" : "play"; onClicked: Media.toggle() }
                    Btn { s: root.s; visible: Media.canNext; sign: "next"; onClicked: Media.next() }
                }
                Fact {
                    sign: "clock"; dim: !Pomodoro.running
                    text: Pomodoro.name + " " + Pomodoro.time; note: Pomodoro.about + (Pomodoro.today ? ", " + Pomodoro.today + " today" : "")
                    Btn { s: root.s; visible: Pomodoro.begun; text: "reset"; onClicked: Pomodoro.reset() }
                    Btn { s: root.s; on: Pomodoro.begun; text: Pomodoro.running ? "pause" : "start"; onClicked: Pomodoro.toggle() }
                }
                Column {
                    id: news
                    readonly property int room: Math.max(1, Math.floor((1200 - lines.y - y - 34) / 58))
                    readonly property bool pending: Updates.list.length > 0
                    width: parent.width
                    spacing: 6
                    Head { width: parent.width; height: 34; s: root.s; text: "notices"; note: Notifs.all.length ? "clear" : "all quiet"; link: Notifs.all.length > 0; onClicked: Notifs.clear() }
                    component Line: Lean {
                        id: line
                        property color mark: root.s.rest
                        property string text
                        property string from
                        property string when
                        property bool closes: true
                        signal gone
                        signal clicked
                        width: lines.width; height: 52; by: 13
                        fill: over.containsMouse ? root.s.over : root.s.row
                        Lean { width: 21; height: parent.height; by: 13; fill: line.mark }
                        Mono { x: 38; base: 22; width: parent.width - 92; s: root.s; font.bold: true; text: line.text }
                        Mono { x: 35; base: 42; width: parent.width - 220; s: root.s; color: root.s.muted; font.pixelSize: 14; text: line.from }
                        Mono { end: line.width - (line.closes ? 58 : 24); base: 42; s: root.s; color: root.s.muted; font.pixelSize: 14; text: line.when }
                        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: line.clicked() }
                        Sign { visible: line.closes; x: parent.width - 44; y: 18; width: 16; height: 16; name: "x"; ink: away.containsMouse ? root.s.accText : root.s.sub; MouseArea { id: away; anchors { fill: parent; margins: -9 } hoverEnabled: true; onClicked: line.gone() } }
                    }
                    Line { visible: news.pending; closes: false; text: Updates.list.length + (Updates.list.length === 1 ? " package is ready" : " packages are ready"); from: "updates"; when: "show them"; onClicked: root.more("Pending", news) }
                    Repeater {
                        model: ScriptModel { values: Notifs.all.slice(0, news.room - news.pending) }
                        Line { required property var modelData; mark: modelData.critical || !modelData.read ? root.s.acc : root.s.rest; text: modelData.title || modelData.body; from: Kit.whole(modelData.app ?? ""); when: modelData.when; onClicked: { modelData.click(); if (modelData.answers) root.leave() } onGone: modelData.drop() }
                    }
                }
            }

            // Right of the scabbard: day or night, and the way out.
            Mono { s: root.s; end: 592; base: 1226; color: root.s.accText; font.bold: true; text: "// look" }
            Row {
                anchors { right: parent.right; rightMargin: 28 }
                y: 1240
                spacing: -2
                Btn { s: root.s; text: "by the hour"; on: Choice.data.sun === true; onClicked: Choice.set({ sun: true }) }
                Btn { s: root.s; text: "light"; on: Choice.data.sun !== true && Look.light; onClicked: Choice.set({ look: "light", sun: false }) }
                Btn { s: root.s; text: "dark"; on: Choice.data.sun !== true && !Look.light; onClicked: Choice.set({ look: "dark", sun: false }) }
            }
            Mono { s: root.s; end: 592; base: 1326; color: root.named ? root.s.fg : root.s.muted; font { pixelSize: 15; bold: !!root.named } text: root.named || "settings, lock, power" }
            Row {
                anchors { right: parent.right; rightMargin: 28 }
                y: 1342
                Repeater {
                    model: [["gear", "all settings"], ["lock", "lock"], ["moon", "sleep"], ["out", "log out"], ["again", "restart"], ["power", "shut down"]]
                    Btn {
                        required property var modelData
                        s: root.s; height: 48; width: 53; by: 13
                        sign: modelData[0]
                        ink: modelData[0] === "power" ? root.s.accText : root.s.fg
                        onHeldChanged: if (held) root.named = modelData[1]; else if (root.named === modelData[1]) root.named = ""
                        onClicked: {
                            const what = modelData[1];
                            if (what === "all settings") return Settings.show();
                            if (what !== "lock") return Switches.question(({ sleep: "suspend", "log out": "logout", restart: "reboot", "shut down": "poweroff" })[what]);
                            root.leave();
                            if (root.guest) Command.done();
                            Switches.lock();
                        }
                    }
                }
            }
        }

        // Her scabbard goes on over the corner of the panel.
        Image { visible: root.bare && Look.picture("samurai").endsWith("/" + root.t.picture); source: visible ? Themes.pictures + "samurai/pieces/sheath.png" : ""; x: 1350 + (root.wide - 2560) * 0.6; y: 761; mipmap: true }

        // what is behind a line
        Item {
            id: beside
            visible: root.drawer !== ""
            x: Math.max(20, page.x - width - 40)
            y: Math.max(90, Math.min(1400 - height, root.drawerY - 60))
            width: 600; height: inside.height + 116
            Draw {
                anchors.fill: parent
                pad: 60
                on: [root.s, parent.height]
                draw: (c, w, h) => {
                    Kit.claw(c, w - 60, h - 16, -40, h + 20, 44, 20); Kit.claw(c, w + 30, 30, w - 20, h * .6, 34, 12, Kit.SEAS);
                    Kit.sheet(c, [[30, 0], [w, 8], [w - 8, h - 30], [w - 36, h], [0, h - 8], [8, 40]], root.s.sheet, () => Kit.poly(c, [[w - 150, 0], [w, 8], [w - 4, h * .6]], root.s.sheet3));
                }
            }
            MouseArea { anchors.fill: parent }
            Big { x: 38; base: 60; s: root.s; text: ({ Networks: "network", Devices: "bluetooth", Mixer: "sound", Pending: "updates" })[root.drawer] ?? "" }
            Sign { x: 548; y: 36; width: 20; height: 20; name: "x"; ink: root.s.sub; MouseArea { anchors { fill: parent; margins: -10 } onClicked: root.drawer = "" } }
            Loader {
                id: inside
                x: 26; y: 84
                Connections { target: root; function onDrawerChanged() { if (root.drawer) inside.setSource(root.drawer + ".qml", { s: root.s, width: 548 }); else inside.source = "" } }
            }
        }

        MouseArea { visible: Switches.ask; anchors.fill: parent; onClicked: Switches.answer(false) }
        Ask { s: root.s; x: Math.max(20, (root.drawer ? beside.x : page.x) - width - 40); y: 620; width: 560 }
    }
}
