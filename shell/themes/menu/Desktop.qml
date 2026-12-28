import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "skin.js" as Skin

// The main menu on a screen without windows. With a window there it is one flat colour with the plates around the tiled ones.
PanelWindow {
    id: root
    required property var t
    required property var modelData
    readonly property var s: Skin.of(t, Look.light)
    readonly property var c: s.now
    readonly property bool shown: Windows.bare.includes(modelData?.name)
    property int chosen: 0

    // Each keeps its number in `live`, also when others are switched off.
    readonly property var words: [["party", "仲間", 0], ["play", "遊ぶ", 1], ["listen", "聴く", 2], ["plan", "予定", 3], ["system", "状態", 4]].filter(word => Look.shows(word[0]))
    onWordsChanged: chosen = Math.max(0, Math.min(words.length - 1, chosen))
    // The window used last, whose team the party line shows.
    readonly property var last: Hyprland.toplevels.values.reduce((a, b) => a && Windows.age(a) <= Windows.age(b) ? a : b, null)
    readonly property var team: Windows.teams.find(s => s.id === Windows.idOf(last?.workspace)) ?? null
    function short(text, most) { return text.length > most ? text.slice(0, most - 1) + "…" : text }    // the count behind it stays
    readonly property var live: [
        [team ? `${team.windows.length} open · team ${Windows.called(team)}` : "no windows open", ""],
        [Games.all ? `${Games.all} ${Games.all === 1 ? "game" : "games"} installed` : "no games installed", Object.entries(Games.counts).map(g => g.join(" ")).join(" · ")],
        [Media.title || "nothing playing", (Media.player && !Media.playing ? "paused  " : "") + Media.time],
        [Todo.rest.length ? short(Todo.rest[0].what, 22) + (Todo.rest.length > 1 ? ` · ${Todo.rest.length - 1} more` : "") : "nothing to do",
            Todo.next ? `next: ${Settings.date(Todo.next.when, Todo.next.when - clock.date < 6 * 86400000 ? "ddd" : "d MMM").toLowerCase()} ${Todo.next.time && Settings.time(Todo.next.when)} ${Todo.next.what}`.replace("  ", " ") : ""],
        [[["cpu", Stats.cpu, Stats.cpuHeat], ["gpu", Stats.gpu, Stats.gpuHeat]].filter(s => !isNaN(s[1])).map(s => `${s[0]} ${Math.round(s[1])}%` + (isNaN(s[2]) ? "" : ` ${Math.round(s[2])}°`)).join(" · "),
            `mem ${Stats.memory.toFixed(1)} of ${Math.floor(Stats.memoryAll)} gb · net ↓ ${Net.rate} mb/s`]
    ]

    // Each word does what it says: the window used last, the games, the song, the month with what is to do, config.
    function open(index) {
        switch (words[index]?.[0]) {
        case "party": if (last) Windows.go(last); else Hyprland.dispatch('hl.dsp.event("aryshell command")'); break;
        case "play": Hyprland.dispatch('hl.dsp.event("aryshell command play")'); break;
        case "listen": Busy.toggle("dashboard", "media"); break;
        case "plan": Busy.toggle("dashboard", "plan"); break;
        case "system": Busy.toggle("config");
        }
    }

    // The band stands where something goes on: it moves to the song when that begins.
    readonly property bool playing: Media.playing
    onPlayingChanged: listen()
    Component.onCompleted: listen()
    function listen() { if (playing) chosen = Math.max(0, words.findIndex(word => word[0] === "listen")) }

    screen: modelData
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    // Not the background: a wallpaper program may be there, in front of us.
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "aryshell-desktop"
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: c.bg

    // Hyprland gives the keys to a screen of ours only when the pointer moves over it. So: move it to where it is.
    onShownChanged: if (shown && Hyprland.focusedMonitor?.name === modelData?.name) nudge.restart()
    Timer { id: nudge; interval: 50; onTriggered: if (root.shown) Hyprland.dispatch("hl.dsp.cursor.move(hl.get_cursor_pos())") }

    // For tools/check-desktop.py.
    IpcHandler {
        target: "desktop"
        enabled: Quickshell.env("ARYSHELL_BENCH") === "1" && root.modelData === Quickshell.screens[0]
        function state(): string { return JSON.stringify({ shown: root.shown, chosen: root.chosen, weather: Weather.text, live: root.live, peak: Math.max(...Media.peaks) }) }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.shown }

    component Mono: Text {
        color: root.c.fg
        textFormat: Text.PlainText
        elide: Text.ElideRight
        maximumLineCount: 1
        font { family: root.t.fonts.mono; pixelSize: 16 }
    }
    component Kanji: Text {
        color: root.c.fg
        font { family: "Noto Sans CJK JP"; weight: Font.Black; pixelSize: 28 }
    }
    // The large type leans 8 degrees, from the foot of its letters.
    component Large: Slant {
        property real from
        lean: 0.1405
        x: from + lean * height / 2
    }

    Plates { t: root.s; c: root.c; screen: root.modelData }

    Item {
        visible: root.shown
        id: sheet
        focus: true
        // A screen that is higher than wide keeps the page in its middle, and the stripes run on.
        readonly property real spare: height - 1440
        width: root.width / scale
        height: root.height / scale
        scale: Math.min(root.height / 1440, root.width / 2560)
        transformOrigin: Item.TopLeft

        Keys.onUpPressed: root.chosen = Math.max(0, root.chosen - 1)
        Keys.onDownPressed: root.chosen = Math.min(root.words.length - 1, root.chosen + 1)
        Keys.onReturnPressed: root.open(root.chosen)
        Keys.onEnterPressed: root.open(root.chosen)

        Item {
            x: Math.max(0, parent.width - 2560)
            Slant { lean: 320 / 1440; x: 1360; width: 1400; height: sheet.height; Rectangle { anchors.fill: parent; antialiasing: true; color: root.c.slab } }
            // Flat halftone in the corner, three sizes of dots.
            Canvas {
                x: sheet.width - Math.max(0, sheet.width - 2560) - 640; y: sheet.height - 640
                width: 640; height: 640
                property color ink: root.c.onSlab
                onInkChanged: requestPaint()
                onPaint: {
                    const p = getContext("2d");
                    p.reset();
                    p.fillStyle = ink;
                    [[640, 2.3], [800, 3.7], [960, 5]].forEach(([from, radius], i) => {
                        p.save();
                        p.beginPath();
                        p.moveTo(from, 0); p.lineTo(from + (i < 2 ? 160 : 640), 0); p.lineTo(0, from + (i < 2 ? 160 : 640)); p.lineTo(0, from);
                        p.closePath();
                        p.clip();
                        p.beginPath();
                        for (let y = 8; y < 640; y += 16) for (let x = 8; x < 640; x += 16) {
                            if (x + y < from - 16 || i < 2 && x + y > from + 176) continue;
                            p.moveTo(x + radius, y);
                            p.arc(x, y, radius, 0, 2 * Math.PI);
                        }
                        p.fill();
                        p.restore();
                    });
                }
            }
            // The figure is somebody's picture, cut out by tools/cutout.py: see wallpapers/others/README.md.
            Image {
                x: 1390 - Math.max(0, width - 1172); y: 76 + sheet.spare / 2      // a wider one goes on to the left, under the stripes
                // Drawn at 1364 high; a picture twice as large is for screens with more points than the sheet has.
                readonly property int times: Math.max(1, Math.round(implicitHeight / 1364))
                width: implicitWidth / times; height: implicitHeight / times
                mipmap: times > 1
                // Kept once, as a texture.
                cache: false
                source: Look.picture("menu")
            }
            // The stripes lie on the figure, so that a shoulder ends under them and not in a straight cut before them.
            Repeater {
                model: [[100, 1260, root.c.bg], [1236, 8, root.c.fg], [1272, 60, root.c.deep]]
                Slant {
                    required property var modelData
                    lean: 320 / 1440
                    x: modelData[0]
                    width: modelData[1]
                    height: sheet.height
                    Rectangle { anchors.fill: parent; antialiasing: true; color: parent.modelData[2] }
                }
            }
            Repeater {
                model: "メインメニュー".split("")
                Kanji {
                    required property string modelData
                    required property int index
                    x: 2494 - width / 2
                    y: sheet.spare / 2 + 297 + 59.4 * index + (56 - height) / 2
                    text: modelData
                    color: root.c.onSlab
                    font { pixelSize: 56; features: { "vert": 1 } }
                }
            }
        }

        Item {
            y: sheet.spare / 2
            width: parent.width; height: 1440
            Part { name: "Clock"; fit: true; visible: Look.shows("clock"); x: 104; y: 96; width: 640; height: 264 }
            Large {
                visible: Look.shows("date")
                from: 760; y: 133; height: 80
                Display { t: root.s; renderTypeQuality: Text.VeryHighRenderTypeQuality; text: Settings.date(clock.date, "ddd d MMM"); color: root.c.fg; font.pixelSize: 80 }
            }
            Kanji { id: weekday; visible: Look.shows("date"); x: 760; y: 224; text: "日月火水木金土"[clock.date.getDay()] + "曜日" }
            Mono { visible: Look.shows("weather"); anchors { left: weekday.right; leftMargin: 10; baseline: weekday.baseline; baselineOffset: -4 } width: Math.min(implicitWidth, 470); elide: Text.ElideRight; text: Weather.text }

            Slant {
                visible: root.words.length > 0
                x: -80; y: 430 + 160 * root.chosen
                width: 1290; height: 140
                Rectangle { anchors.fill: parent; antialiasing: true; color: root.c.acc }
                Behavior on y { enabled: Look.motion !== "none"; NumberAnimation { duration: 90 } }
            }
            Repeater {
                model: root.words
                MouseArea {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool on: index === root.chosen
                    readonly property color ink: on ? root.s.now.black : root.c.fg
                    readonly property color faint: on ? "#2f3d00" : root.c.muted
                    readonly property int number: modelData[2]
                    readonly property var live: root.live[number]
                    y: 430 + 160 * index
                    width: 1210; height: 140
                    hoverEnabled: true
                    onPositionChanged: root.chosen = index
                    onClicked: root.open(index)

                    Mono { x: 112; y: 15; text: "0" + (row.index + 1); color: row.faint }
                    Large {
                        from: 172; y: 1; height: 136
                        Display { id: word; t: root.s; renderTypeQuality: Text.VeryHighRenderTypeQuality; text: row.modelData[0]; color: row.ink; font.pixelSize: 136 }
                        Kanji { anchors { left: word.right; leftMargin: 20; baseline: word.baseline; baselineOffset: -12 } text: row.modelData[1]; color: row.ink }
                    }
                    Mono {
                        x: 800; y: 32
                        width: 450 - 36 * row.index      // as far as the lean of the stripe leaves room
                        text: row.live[0]
                        color: row.ink
                        font.pixelSize: 18
                    }
                    Row {
                        x: 800; y: 60
                        visible: row.number === 0
                        spacing: 4
                        Repeater {
                            model: row.number === 0 ? root.team?.windows.slice(0, 11) ?? [] : []
                            Emblem { required property var modelData; t: root.s; w: modelData; on: false }
                        }
                    }
                    Slant {
                        id: bars
                        x: 800 + lean * height / 2; y: 58
                        visible: row.number === 2 && Media.playing
                        width: visible ? 213 : 0; height: 32
                        Repeater {
                            model: row.number === 2 ? 24 : 0
                            Rectangle {
                                required property int index
                                x: 9 * index
                                anchors.bottom: parent.bottom
                                width: 6
                                height: 4 * Math.max(1, Math.round(8 * Media.peaks[index]))
                                antialiasing: true
                                color: row.ink
                            }
                        }
                    }
                    Mono {
                        x: 800 + (bars.visible ? 233 : 0); y: bars.visible ? 67 : 63
                        width: 450 - 36 * row.index
                        text: row.live[1]
                        color: row.faint
                        font.pixelSize: 14
                    }
                }
            }

            // The song's words stand below the list, where the hints are otherwise.
            Verse { id: verse; visible: Lyrics.here && Look.shows("listen"); x: 172; y: 1246; width: 880; t: root.s; ink: root.c.fg; faint: root.c.muted }
            Kanji { visible: verse.visible; x: 112; y: 1246 + verse.slot - 46; text: "♪"; color: root.c.muted }

            Row {
                visible: !verse.visible
                x: 112; y: 1344
                spacing: 28
                Repeater {
                    model: [["↑", "↓", "choose"], ["enter", "open"], ["super", "tab", "party select"], ["super", "space", "command"]]
                    Row {
                        id: hint
                        required property var modelData
                        spacing: 8
                        Repeater {
                            model: hint.modelData.slice(0, -1)
                            Chip { required property string modelData; t: root.s; key: modelData; size: 14 }
                        }
                        Mono { anchors.verticalCenter: parent.verticalCenter; text: hint.modelData[hint.modelData.length - 1]; color: root.c.muted; font.pixelSize: 14 }
                    }
                }
            }
        }
    }
}
