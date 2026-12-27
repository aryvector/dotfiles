import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "kit.js" as Kit
import "skin.js" as Skin

// The hour stands behind her in slabs, the sword lies in front and cuts it. With windows only the black is left, and four
// strokes of a brush in the gap round the one in use.
PanelWindow {
    id: root
    required property var t
    required property var modelData
    readonly property var s: Skin.of(t, Look.light)
    readonly property bool shown: Windows.bare.includes(modelData?.name)
    readonly property bool ready: figure.status !== Image.Loading && wall.status !== Image.Loading
    // A picture of the owner fills the ground, and she steps back.
    readonly property string picture: Look.picture("samurai")
    readonly property bool own: !!picture && !picture.endsWith("/" + t.picture)
    // A figure that is cut out stands where she does, on a ground of its own. "at" is the place of its left edge, "face" that of its face in the file.
    readonly property var hero: { const it = own ? t.pictures?.[picture.split("/").pop()] : null; return it?.at === undefined ? null : it }
    // The settings came: she makes room.
    readonly property bool between: Busy.beside !== "" && Busy.beside === modelData?.name && width >= 1.33 * height      // the launcher on her left, control on her right
    readonly property bool aside: between || Busy.sheet === "config" && Busy.sheetScreen === modelData?.name
    property var frames: ({})               // address: { x, y, w, h }, the tiled windows
    readonly property var front: frames[Windows.front?.address] ?? null

    screen: modelData
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "aryshell-desktop"
    color: s.bg

    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.shown }
    readonly property var today: new Date(clock.date.getFullYear(), clock.date.getMonth(), clock.date.getDate())
    // ISO 8601: the week belongs to the year of its Thursday.
    readonly property int week: {
        const thursday = new Date(today);
        thursday.setDate(today.getDate() + 3 - (today.getDay() + 6) % 7);
        return 1 + Math.floor(Math.round((thursday - new Date(thursday.getFullYear(), 0, 1)) / 86400000) / 7);
    }
    // For the checks.
    IpcHandler {
        target: "desktop"
        enabled: Quickshell.env("ARYSHELL_BENCH") === "1" && root.modelData === Quickshell.screens[0]
        function state(): string {
            return JSON.stringify({ shown: root.shown, weather: Look.shows("weather") ? Weather.text : "", todo: Todo.all.map(task => task.what), song: Media.title, time: Media.time, cpu: Stats.cpu, peak: Math.max(...Media.peaks), frames: root.frames, mood: spirit.mood });
        }
    }
    // hypr.lua says where the tiled windows are.
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "custom" || !event.data.startsWith("aryshell frames " + root.modelData.name + " ")) return;
            const all = {};
            // Hyprland cuts an event after 1024 letters: the last one may be incomplete.
            for (const part of event.data.slice(17 + root.modelData.name.length).split(";")) {
                const [address, x, y, w, h] = part.split(",");
                if (h) all[address] = { x: x - root.modelData.x, y: y - root.modelData.y, w: +w, h: +h };
            }
            root.frames = all;
        }
    }

    // ---- with windows: a thin line round each, the strokes round the one in use
    Repeater {
        model: root.shown ? [] : Object.values(root.frames).filter(at => at !== root.front)
        Rectangle { required property var modelData; x: modelData.x - 6; y: modelData.y - 6; width: modelData.w + 12; height: modelData.h + 12; color: "transparent"; border { width: 2; color: root.s.line } }
    }
    Draw {
        readonly property var at: root.front ?? { x: 0, y: 0, w: 100, h: 100 }
        visible: !root.shown && !!root.front
        x: at.x; y: at.y; width: at.w; height: at.h
        pad: 40
        on: [at, visible]
        draw: (c, w, h) => { if (visible) Kit.strokes(c, 0, 0, w, h, 11) }
    }

    // ---- without: the picture
    Item {
        id: sheet
        readonly property bool tall: root.height > root.width      // upright: the time and the cards above her, not beside
        readonly property real k: tall ? root.width / 1600 : Math.min(root.width / 2560, root.height / 1440)
        visible: root.shown
        width: root.width / k; height: root.height / k
        scale: k
        transformOrigin: Item.TopLeft
        readonly property real far: width - 2560         // on a wider screen: what stands right goes with the edge
        readonly property real low: height - 1440
        readonly property real down: tall ? 0 : low

        Draw {
            anchors.fill: parent
            on: root.s
            draw: (c, w, h) => Kit.ground(c, w, h, root.s)
        }
        Image { id: wall; visible: root.own; anchors.fill: parent; source: root.hero ? root.picture.replace(/([^/]+)\.png$/, "pieces/$1.jpg") : root.own ? root.picture : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: root.width }
        component Art: Image { property string name; source: name && !root.own ? Themes.pictures + "samurai/pieces/" + name + ".png" : ""; asynchronous: true; mipmap: true }
        Art { name: "claw-tr"; x: 2130 + sheet.far; y: 40; width: 430; height: 490 }
        Art { name: "claw-bl"; x: -30; y: 840 + sheet.low; width: 690; height: 602 }
        Art { name: "claw-br"; x: 1890 + sheet.far; y: 830 + sheet.low; width: 670; height: 620 }
        Draw { visible: !root.own; y: 200; width: 480; height: 420; draw: c => { Kit.claw(c, -60, 390, 420, 360, 70, -30); Kit.claw(c, -40, 50, 250, 220, 44, 20) } }

        Part { name: "Clock"; z: root.hero && sheet.tall ? 1 : 0; fit: true; visible: Look.shows("clock"); x: sheet.tall ? 44 : 64 + sheet.far * 0.4; y: 206 + sheet.down * 0.4; width: 1515; height: 830 }

        Draw { visible: !root.own; x: 1680 + sheet.far; y: 720 + sheet.low - sheet.down; width: 960; height: 320; draw: c => { Kit.claw(c, 940, 40, 20, 140, 60, -30); Kit.claw(c, 920, 290, 300, 240, 46, 20) } }

        Item {
            id: her
            visible: !root.own || !!root.hero
            // The files of the others end at the edges of the screen, so they only move sideways, and not further than control, which is cut at its foot, hides.
            readonly property real big: sheet.tall ? 1.25 : sheet.height / 1440      // upright: below the cards
            function stand(it) {
                if (sheet.tall) return Math.max(1600 - 2560 * big, Math.min(0, 800 - it.face * big));
                const rest = sheet.width - (2560 - it.at) * big;
                const face = it.face * big, most = rest - 350;
                return root.between ? Math.max(most, 1610 + sheet.far * 0.6 - face) : root.aside ? Math.max(most, Math.min(rest, 1450 + sheet.far * 0.6 - face)) : rest;
            }
            x: root.hero ? stand(root.hero) : (root.between ? 560 : root.aside ? 735 : 804) + sheet.far * (root.aside ? 0.6 : 1); y: root.hero ? sheet.height - 1440 * big : (root.aside ? 76 : 44) + sheet.low
            scale: root.hero ? big : root.aside ? 0.62 / 0.7 : 1
            transformOrigin: Item.TopLeft
            Behavior on scale { enabled: Look.motion === "full"; NumberAnimation { duration: 160; easing.type: Easing.OutQuint } }
            Behavior on x { enabled: Look.motion === "full"; NumberAnimation { duration: 160; easing.type: Easing.OutQuint } }
            Behavior on y { enabled: Look.motion === "full"; NumberAnimation { duration: 160; easing.type: Easing.OutQuint } }
            Image {
                id: figure
                source: root.own && !root.hero ? "" : root.picture
                asynchronous: true
                // Upright the top of the file is on the screen: there it fades.
                layer { enabled: sheet.tall && !!root.hero; effect: MultiEffect { maskEnabled: true; maskSource: fade; maskThresholdMin: 0.5; maskSpreadAtMin: 1 } }
            }
            Rectangle { id: fade; visible: false; width: 2560; height: 1440; layer.enabled: sheet.tall && !!root.hero; gradient: Gradient { GradientStop { position: 0; color: "transparent" } GradientStop { position: 0.24; color: "white" } } }
            // Without the pictures only the sword is there, before a moon.
            Loader {
                id: moon
                active: figure.status === Image.Error || !root.own && !root.picture
                sourceComponent: Moon { s: root.s; middle: 1280 }      // right of the last figure of the time
            }
        }

        // ---- the machine
        Item {
            id: machine
            // They stand on her hair, which is dark all day, or on a plate, which is not.
            readonly property bool bare: root.s.light && (plate.visible || figure.status !== Image.Ready)
            readonly property var facts: [["cpu", Stats.cpu / 100, percent(Stats.cpu, Stats.cpuHeat)], ["gpu", Stats.gpu / 100, percent(Stats.gpu, Stats.gpuHeat)],
                ["memory", Stats.memory / Math.max(1, Stats.memoryAll), `${Stats.memory.toFixed(1)} of ${Math.round(Stats.memoryAll)} gb`]].filter(fact => !isNaN(fact[1]))
            function percent(load, heat) { return Math.round(load) + " %" + (isNaN(heat) ? "" : "  " + Math.round(heat) + "°") }
            visible: Look.shows("system") && !root.aside
            x: sheet.far; y: sheet.low - sheet.down + (root.hero && (root.hero.low || sheet.tall) ? 530 : 0)      // over her hair, or in the corner; lower where a face is
            Draw {
                x: 2000; y: 210; width: 660; height: 540
                draw: c => {
                    const glow = c.createRadialGradient(.5, .5, 0, .5, .5, .5);
                    glow.addColorStop(0, "rgba(95,214,221,.42)"); glow.addColorStop(1, "rgba(42,167,180,0)");
                    c.scale(660, 540); c.fillStyle = glow; c.fillRect(0, 0, 1, 1);
                }
            }
            // Without her hair behind them they need a ground of their own.
            Draw {
                id: plate
                visible: root.own || moon.active
                x: 2112; y: 654; width: 430; height: 226
                pad: 10
                on: root.s
                draw: (c, w, h) => Kit.slab(c, [[0, 14], [w, 0], [w - 4, h], [44, h - 8]], { fill: root.s.s1, line: root.s.hair, tone: () => Kit.poly(c, [[w * .8, -5], [w + 9, -5], [w + 9, h + 5], [w * .64, h + 5]], root.s.s2) })
            }
            Spirit { id: spirit; x: 2120; y: 262; transformOrigin: Item.BottomRight; scale: root.hero?.low ? 0.62 : 1 }      // small where an arm is
            Mono { s: root.s; end: 2520; base: 694; font.bold: true; color: machine.bare ? root.s.fg : spirit.ink; text: spirit.mood }
            Repeater {
                model: machine.facts.length
                Meter {
                    required property int index
                    readonly property var fact: machine.facts[index] ?? machine.facts[0]
                    x: 2150 + 20 * index; y: 704 + 56 * index
                    width: 370 - 20 * index
                    s: root.s
                    name: fact[0]; value: fact[1]; says: fact[2]
                    ink: index ? Kit.C.sea : spirit.ink
                    words: machine.bare ? root.s.fg : "#fdfcf8"; quiet: machine.bare ? root.s.sub : "#d9d4d1"; off: machine.bare ? root.s.off : "#514b4d"
                }
            }
            MouseArea { x: 2120; y: 262; width: 420; height: 610; onClicked: Busy.toggle("dashboard") }
        }

        // ---- what hangs on the wall
        Papers { visible: Look.shows("week"); x: -20; y: 52; s: root.s; today: root.today }
        // It begins beside the plate with am or pm.
        Lyric { readonly property int beside: Settings.twelve && Look.shows("clock") ? 152 : 0; x: 64 + beside; most: 1180 - beside; y: 962 + sheet.down; s: root.s }
        Cape { visible: Look.shows("weather"); x: 44; y: 1078 + sheet.down; s: root.s; week: root.week }
        Disc { visible: Look.shows("music"); x: 440; y: 1098 + sheet.down; s: root.s }
        Charm { visible: Look.shows("todo"); x: 884; y: 1074 + sheet.down; s: root.s }
    }
}
