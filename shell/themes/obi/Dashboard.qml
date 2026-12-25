import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.core
import qs.services
import "Words.js" as Words

// The jacket, 表紙, taken off the book and laid flat: the front cover with the hour and the sky, the spine with the date, the
// back cover with the workspaces and what is planned, the flap with the machine. The obi is still around it and carries the
// song. Super+Shift+X; Esc or a click beside the jacket closes it.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property color ink: t.dark.onObi
    readonly property var printed: ({ fg: ink, muted: ink, acc: ink, bg: t.dark.obi })     // the colours on the band
    readonly property real unit: screen.height / 1440
    readonly property real hair: Math.max(1, 1 / unit)       // a thin line is never less than one pixel, or it goes missing
    readonly property real wide: screen.width / unit
    property real openedAt: Date.now()

    // The folds, from the left edge of the jacket.
    readonly property real spine: jacket.width - 1366
    readonly property real back: spine + 124
    readonly property real flap: jacket.width - 488

    function leave() { if (Busy.sheet === "dashboard") Busy.sheet = "" }      // not the one that comes after it
    Component.onCompleted: { Hyprland.refreshToplevels(); Updates.look() }

    screen: bar.screen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins.bottom: 52 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-dashboard"
    HyprlandFocusGrab { active: true; windows: [root, root.bar]; onCleared: root.leave() }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "dashboard" } }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    FileView { id: os; path: "/etc/os-release"; blockLoading: true; printErrors: false }
    FileView { id: kernel; path: "/proc/sys/kernel/osrelease"; blockLoading: true; printErrors: false }
    FileView { id: uptime; path: "/proc/uptime"; blockLoading: true; printErrors: false }
    Connections { target: clock; function onDateChanged() { uptime.reload() } }

    component Small: Mono { t: root.t; color: root.c.muted; font.pixelSize: 17 }
    component Fold: Dashes { upright: true; width: 1; weight: root.hair; color: root.c.muted }

    Rectangle { anchors.fill: parent; color: root.c.veil }
    MouseArea { anchors.fill: parent; onClicked: root.leave() }

    Item {
        width: root.wide; height: 1388
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => {
            event.accepted = true;
            if (event.key === Qt.Key_Escape) root.leave();
            else if (event.key === Qt.Key_Space && Media.player?.canTogglePlaying) Media.player.togglePlaying();
            else if (event.key === Qt.Key_Left) month.turn--;
            else if (event.key === Qt.Key_Right) month.turn++;
            else if (event.key === Qt.Key_Home) month.turn = 0;
            else event.accepted = false;
        }

        // Printers' marks beside the sheet: where it is folded.
        Repeater {
            model: [0, root.spine, root.back, root.flap, jacket.width - 1]
            Rectangle { required property real modelData; x: jacket.x + modelData; y: 14; width: root.hair; height: 16; color: root.c.muted }
        }

        Rectangle {
            id: jacket
            x: 56; y: 38
            width: root.wide - 112; height: 1022
            color: root.c.bg
            NumberAnimation on y { running: Look.motion !== "none"; from: 78; to: 38; duration: 160; easing.type: Easing.OutQuad }
            MouseArea { anchors.fill: parent }

            // ---- the front cover: the hour, the sky, what comes next
            Item {
                id: cover
                width: root.spine; height: parent.height
                clip: true
                readonly property real part: Math.min(1, (width - 500) / 582)      // smaller on a narrow cover, beside the words
                Art { id: art; y: parent.height - height; width: 1817 * cover.part; height: 1022 * cover.part; scan: 1817; ground: root.c.bg; shift: Math.min(0, place); x: Math.max(0, place)
                    readonly property real place: cover.width - (Look.light ? 1140 : 1625) * cover.part
                    // On a wide cover the left edge of the paper would show.
                    Rectangle { visible: Look.light && art.x > 0 && art.status === Image.Ready; width: 185; height: parent.height; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: root.c.bg } GradientStop { position: 1; color: Qt.alpha(root.c.bg, 0) } } }
                }
                // Without a picture: the name of the theme.
                Text {
                    visible: art.status !== Image.Ready && art.status !== Image.Loading
                    anchors { right: parent.right; rightMargin: 44; bottom: parent.bottom; bottomMargin: 30 }
                    text: "帯"
                    color: root.c.fg
                    renderTypeQuality: Text.VeryHighRenderTypeQuality
                    font { family: "Noto Serif CJK JP"; weight: Font.Medium; pixelSize: 470 * cover.part }
                }
                Small { x: 72; y: 52; text: clock.date.toLocaleDateString(Qt.locale("en_US"), "dddd d MMMM yyyy").toLowerCase() + " · week " + Words.week(clock.date) }
                Clock { t: root.t; x: 60; y: 96; scale: 0.67 }
                Rectangle { x: 72; y: 446; width: 440; height: root.hair; color: root.c.rule }
                Item {
                    id: sky
                    readonly property var now: Weather.now?.current ?? null
                    x: 72; y: 474
                    width: 460
                    Serif { id: degrees; t: root.t; visible: sky.now; text: sky.now ? Math.round(sky.now.temperature_2m) + "°" : ""; color: root.c.fg; font { pixelSize: 112; features: { "lnum": 1 } } }
                    Serif { t: root.t; visible: sky.now; anchors { left: degrees.right; leftMargin: 14; baseline: degrees.baseline } text: sky.now ? Weather.name(sky.now.weather_code) : ""; color: root.c.fg; font { pixelSize: 38; italic: true } }
                    // The first of "4° clear · wind 12 km/h · sunset 16:12" is above in large type.
                    Small { y: 128; text: Weather.text.split(" · ").slice(1).join(" · ") }
                    Serif { t: root.t; visible: !sky.now; y: 6; width: 460; text: Weather.place ? "No weather yet" : "No town set"; color: root.c.fg; font { pixelSize: 44; italic: true } }
                    Small { visible: !sky.now; y: 70; text: Weather.place ? "trying again soon" : "aryshell weather <town>" }
                }
                Serif {
                    t: root.t
                    x: 72; y: 690
                    width: 420
                    wrapMode: Text.Wrap; maximumLineCount: 5
                    topPadding: 0; bottomPadding: 0
                    lineHeight: 0.95
                    text: Todo.next ? "Next: " + Todo.next.what + ", " + Words.when(Todo.next, clock.date) + "." : "Nothing planned. The page is yours."
                    color: root.c.fg
                    font { pixelSize: 38; italic: true }
                }
            }

            // ---- the spine: the date, as on the desktop
            Rectangle {
                x: root.spine
                width: 124; height: parent.height
                color: root.c.card
                Tate { anchors.horizontalCenter: parent.horizontalCenter; y: 56; size: 62; text: Words.day(clock.date); color: root.c.fg }
                Tate { anchors.horizontalCenter: parent.horizontalCenter; y: 620; size: 32; gap: 0.25; weight: Font.Normal; text: Words.weekday(clock.date) + (sky.now ? "　" + Words.sky(sky.now.weather_code) : ""); color: root.c.muted }
            }

            // ---- the back cover: every workspace as a plate with its windows, and the plans
            Item {
                id: plates
                x: root.back + 48; y: 32
                width: root.flap - root.back - 96
                readonly property var teams: Windows.teams.slice(0, 9)
                readonly property int count: Windows.teams.reduce((n, team) => n + team.windows.length, 0)
                Head { t: root.t; c: root.c; text: "plates"; note: plates.count ? plates.count + (plates.count === 1 ? " window" : " windows") : "nothing open" }
                Grid {
                    y: 58
                    columns: plates.teams.length > 4 ? 3 : 2
                    columnSpacing: 24; rowSpacing: 16
                    Repeater {
                        model: plates.teams
                        Item {
                            id: plate
                            required property var modelData
                            required property int index
                            readonly property bool here: index === Windows.current
                            readonly property var screen: Hyprland.workspaces.values.find(s => Windows.idOf(s) === modelData.id)?.monitor ?? Hyprland.focusedMonitor
                            readonly property real k: width / ((screen?.width ?? 2560) / (screen?.scale ?? 1))
                            readonly property real tall: (screen?.height ?? 1440) / (screen?.scale ?? 1) * k
                            function depth(w) { return w.lastIpcObject.fullscreen ? 2 : w.lastIpcObject.floating ? 1 : 0 }
                            function area(w) { const [wide = 0, high = 0] = w.lastIpcObject.size ?? []; return wide * high }
                            width: (plates.width - 24 * (parent.columns - 1)) / parent.columns
                            height: tall + 36
                            MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: { const s = plate.modelData; root.leave(); Windows.enter(s) } }
                            Rectangle { width: parent.width; height: plate.tall; color: root.c.card }
                            Serif { visible: !plate.modelData.windows.length; t: root.t; anchors.horizontalCenter: parent.horizontalCenter; y: (plate.tall - height) / 2; text: "a blank page"; color: root.c.muted; font { pixelSize: 24; italic: true } }
                            Item {
                                width: parent.width; height: plate.tall
                                clip: true
                                Repeater {
                                    // What floats over what is tiled, the small over the large, so that each can be clicked. Fullscreen over all.
                                    model: [...plate.modelData.windows].reverse().sort((a, b) => plate.depth(a) - plate.depth(b) || plate.area(b) - plate.area(a))
                                    Rectangle {
                                        id: win
                                        required property var modelData
                                        readonly property var at: modelData.lastIpcObject
                                        visible: !!at.at
                                        x: ((at.at?.[0] ?? 0) - (plate.screen?.x ?? 0)) * plate.k
                                        y: ((at.at?.[1] ?? 0) - (plate.screen?.y ?? 0)) * plate.k
                                        width: Math.max(36, (at.size?.[0] ?? 0) * plate.k); height: Math.max(28, (at.size?.[1] ?? 0) * plate.k)
                                        color: root.c.bg
                                        // One still for each.
                                        WindowView { id: still; anchors.fill: parent; w: win.modelData; capture: plates.count <= 16 }
                                        Rectangle { anchors.fill: parent; color: "transparent"; border { width: near.containsMouse ? 3 : Math.ceil(root.hair); color: near.containsMouse || win.modelData === Windows.front ? root.c.rule : root.c.muted } }
                                        // Its seal, printed over the lower corner, or in the middle when there is no picture.
                                        Rectangle {
                                            readonly property real side: Math.min(still.hasContent ? 34 : 56, 0.7 * win.height, 0.7 * win.width)
                                            x: still.hasContent ? win.width - side - 5 : (win.width - side) / 2; y: still.hasContent ? win.height - side - 5 : (win.height - side) / 2
                                            width: side; height: side
                                            color: root.c.bg
                                            Seal { anchors.fill: parent; t: root.t; w: win.modelData; ink: root.c.fg; ground: root.c.bg }
                                        }
                                        MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; onClicked: { root.leave(); Hyprland.dispatch(`hl.dsp.focus({ window = "address:0x${win.modelData.address}" })`) } }
                                    }
                                }
                            }
                            Rectangle { width: parent.width; height: plate.tall; color: "transparent"; border { width: plate.here ? 2 : Math.ceil(root.hair); color: plate.here || over.containsMouse ? root.c.rule : root.c.dots } }
                            Serif { id: name; t: root.t; y: plate.tall + 13; width: Math.min(implicitWidth, plate.width - 100); text: plate.modelData.name === plate.modelData.mark ? "Plate " + plate.modelData.mark : (plate.modelData.id > 0 ? plate.modelData.mark + ". " : "") + Words.title(plate.modelData.name); color: root.c.fg; font { pixelSize: 21; italic: true; underline: over.containsMouse } }
                            Small { anchors.right: parent.right; y: plate.tall + 10; font.pixelSize: 16; text: plate.here ? plates.teams.length > 4 ? "here" : "you are here" : plate.modelData.windows.length || ""; color: plate.here ? root.c.acc : root.c.muted }
                        }
                    }
                }
            }
            Item {
                x: root.back + 48; y: 576
                width: root.flap - root.back - 96
                Item {
                    width: 315
                    Head { t: root.t; c: root.c; text: month.name; note: month.turn ? "today" : ""; opens: month.turn !== 0; onClicked: month.turn = 0 }
                    Month { id: month; y: 54; width: parent.width; row: 47; t: root.t; c: root.c; size: 19 }
                    Small { y: 372; width: parent.width; visible: !!month.plan; text: month.plan; color: root.c.fg; font.pixelSize: 16 }
                }
                Item {
                    id: plans
                    x: 343
                    width: parent.width - x
                    readonly property var list: [...(Todo.next ? [Todo.next] : []), ...Todo.rest]
                    Head { t: root.t; c: root.c; text: "to do"; note: plans.list.length ? plans.list.length + " open" : "" }
                    Column {
                        y: 62
                        Repeater {
                            model: plans.list.slice(0, plans.list.length > 5 ? 4 : 5)
                            Item {
                                id: task
                                required property var modelData
                                width: plans.width; height: what.height + 40
                                Rectangle { y: 4; width: 15; height: 15; color: "transparent"; border { width: 1.5; color: task.modelData === Todo.next ? root.c.acc : root.c.fg } }
                                Serif { id: what; t: root.t; x: 27; width: parent.width - x; wrapMode: Text.Wrap; maximumLineCount: 2; text: task.modelData.what; color: root.c.fg; font.pixelSize: 22 }
                                Small { x: 27; y: what.height + 6; width: parent.width - x; font.pixelSize: 15; text: task.modelData.when ? task.modelData.when < clock.date ? "was due " + task.modelData.when.toLocaleDateString(Qt.locale("en_US"), "d MMMM").toLowerCase() : Words.when(task.modelData, clock.date) : "any day"; color: task.modelData === Todo.next ? root.c.acc : root.c.muted }
                            }
                        }
                        Small { visible: plans.list.length > 5; height: 30; x: 27; font.pixelSize: 16; text: `and ${plans.list.length - 4} more in todo.txt` }
                    }
                    Serif { t: root.t; visible: !plans.list.length; y: 66; width: parent.width; text: "Nothing left to do"; color: root.c.fg; font { pixelSize: 27; italic: true } }
                    Small { visible: !plans.list.length; y: 104; text: "the list is todo.txt"; font.pixelSize: 16 }
                }
            }

            // ---- the flap: the machine
            Rectangle {
                id: leaf
                x: root.flap
                width: 488; height: parent.height
                color: root.c.card
                Column {
                    x: 44; y: 44
                    width: 400
                    Item {
                        width: parent.width; height: 90
                        Serif { t: root.t; text: "Jacket"; color: root.c.fg; font { pixelSize: 58; letterSpacing: -1.2 } }
                        Tate { anchors.right: parent.right; y: -4; size: 34; gap: 0.16; text: "表紙"; color: root.c.fg }
                        Rectangle { y: 88; width: parent.width; height: 2; color: root.c.rule }
                    }
                    Head { t: root.t; c: root.c; text: "machine"; note: "the last two minutes" }
                    Repeater {
                        model: [
                            { name: "Processor", part: Stats.cpu / 100, text: Math.round(Stats.cpu) + "%", note: isNaN(Stats.cpuHeat) ? "" : Math.round(Stats.cpuHeat) + "°", past: Stats.past.cpu },
                            { name: "Graphics", part: Stats.gpu / 100, text: Math.round(Stats.gpu) + "%", note: isNaN(Stats.gpuHeat) ? "" : Math.round(Stats.gpuHeat) + "°", past: Stats.past.gpu },
                            { name: "Memory", part: Stats.memory / Stats.memoryAll, text: Stats.memory.toFixed(1), note: "of " + Math.round(Stats.memoryAll) + " gb", past: Stats.past.memory },
                            { name: "Disk", part: Stats.disk / Stats.diskAll, text: String(Math.round(Stats.disk)), note: "of " + Math.round(Stats.diskAll) + " gb", past: null }].filter(row => !isNaN(row.part))
                        Item {
                            id: meter
                            required property var modelData
                            width: 400; height: modelData.past ? 166 : 78
                            Serif { t: root.t; y: 26; text: meter.modelData.name; color: root.c.fg; font.pixelSize: 24 }
                            Row {
                                anchors.right: parent.right
                                spacing: 12
                                Serif { id: figure; t: root.t; y: 12; text: meter.modelData.text; color: root.c.fg; font { pixelSize: 44; features: { "lnum": 1 } } }
                                Small { visible: text; y: 28; text: meter.modelData.note }
                            }
                            // Engraved: a line for the load, hatched down to its base.
                            Row {
                                visible: !!meter.modelData.past
                                y: 62
                                height: 92
                                spacing: 4
                                Repeater {
                                    model: meter.modelData.past ? 60 : 0
                                    Rectangle {
                                        required property int index
                                        anchors.bottom: parent.bottom
                                        width: 2.7; height: 2 + 0.9 * Math.min(100, meter.modelData.past?.[index] ?? 0)
                                        color: index === 59 ? root.c.acc : root.c.fg
                                    }
                                }
                            }
                            Rectangle { visible: !meter.modelData.past; y: 62; width: parent.width; height: root.hair; color: root.c.muted }
                            Rectangle { visible: !meter.modelData.past; y: 60; width: 400 * Math.min(1, meter.modelData.part); height: 4; color: root.c.fg }
                        }
                    }
                    Item { width: 1; height: 12 }
                    Repeater {
                        readonly property int minutes: Math.floor(parseFloat(uptime.text()) / 60) || 0
                        model: [
                            ["network", Net.online ? "↓ " + Net.rate + " mb/s" : "off"],
                            ["updates", Updates.state === "known" ? Updates.list.length ? Updates.list.length + " waiting" : "none" : Updates.busy ? "asking" : Updates.state === "failed" ? "no answer" : ""],
                            ["system", /^PRETTY_NAME="?([^"\n]*)/m.exec(os.text())?.[1] ?? "linux"],
                            ["kernel", kernel.text().trim()],
                            ["up", (minutes >= 1440 ? Math.floor(minutes / 1440) + " d " : "") + (minutes >= 60 ? Math.floor(minutes / 60) % 24 + " h " : "") + minutes % 60 + " min"]].filter(row => row[1])
                        Item {
                            id: fact
                            required property var modelData
                            width: 400; height: 33
                            Small { anchors.verticalCenter: parent.verticalCenter; text: fact.modelData[0] }
                            Small { anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: Math.min(implicitWidth, 290); text: fact.modelData[1]; color: root.c.fg }
                            Dashes { y: 32; width: parent.width; color: root.c.line }
                        }
                    }
                }
            }

            Repeater {
                model: [root.spine, root.back, root.flap]
                Fold { required property real modelData; x: modelData; height: jacket.height }
            }
            Rectangle { anchors.fill: parent; color: "transparent"; border { width: Math.ceil(root.hair); color: root.c.rule } }
        }

        // ---- the obi, wrapped around everything: the song
        Rectangle {
            id: band
            readonly property var player: Media.player
            // Only a picture on this machine is shown: one from elsewhere would tell a stranger what plays.
            readonly property string cover: /^(file:|data:image\/)/.test(player?.trackArtUrl ?? "") ? player.trackArtUrl : ""
            y: 1060
            width: parent.width; height: 328
            color: root.t.dark.obi
            MouseArea { anchors.fill: parent }

            component Label: Mono { t: root.t; color: root.ink; font.pixelSize: 17 }
            component Knob: Rectangle {
                id: knob
                property string path
                signal clicked
                width: 52; height: 44
                color: touch.containsMouse && enabled ? root.ink : "transparent"
                border { width: Math.ceil(root.hair); color: root.ink }
                opacity: enabled ? 1 : 0.4
                Picto { anchors.centerIn: parent; field: 20; solid: true; color: touch.containsMouse && knob.enabled ? root.t.dark.obi : root.ink; path: knob.path }
                MouseArea { id: touch; anchors.fill: parent; hoverEnabled: true; onClicked: knob.clicked() }
            }

            // on the front
            Rectangle {
                x: 128; y: 42
                width: 244; height: 244
                color: root.ink
                Text { anchors.centerIn: parent; text: "帯"; color: root.t.dark.obi; font { family: "Noto Serif CJK JP"; weight: Font.Medium; pixelSize: 168 } }
                Image { anchors { fill: parent; margins: 1 } source: band.cover; sourceSize: Qt.size(488, 488); fillMode: Image.PreserveAspectCrop; asynchronous: true }
            }
            Item {
                x: 412
                width: jacket.x + root.spine - x - 48; height: parent.height
                Label { y: 38; text: "// " + (!band.player || Media.playing ? "now playing" : "paused"); font { pixelSize: 16; letterSpacing: 1.3 } }
                Serif {
                    t: root.t
                    y: 70
                    width: parent.width; height: 76
                    fontSizeMode: Text.HorizontalFit; minimumPixelSize: 40
                    verticalAlignment: Text.AlignVCenter
                    text: band.player ? Notifs.clean(Media.title, 90) : "Nothing playing"
                    color: root.ink
                    font { pixelSize: 64; italic: true }
                }
                Label { y: 150; width: parent.width; font.pixelSize: 19; text: band.player ? [band.player.trackArtist, band.player.trackAlbum].map(s => Notifs.clean(s ?? "", 60)).filter(s => s).join(" · ") || "unknown artist" : "play a song and it shows up here" }
                Row {
                    visible: !!band.player
                    y: 194
                    spacing: 8
                    Knob { enabled: !!band.player?.canGoPrevious; path: "M3 3h2.500v14H3zM17 3v14L6.500 10z"; onClicked: band.player.previous() }
                    Knob { enabled: !!band.player?.canTogglePlaying; path: Media.playing ? "M4 3h4v14H4zM12 3h4v14h-4z" : "M4 3v14l13-7z"; onClicked: band.player.togglePlaying() }
                    Knob { enabled: !!band.player?.canGoNext; path: "M14.500 3H17v14h-2.500zM3 3v14l10.500-7z"; onClicked: band.player.next() }
                }
                Item {
                    visible: !!band.player
                    x: 204; y: 194
                    width: parent.width - x; height: 44
                    readonly property bool known: !!band.player?.lengthSupported && band.player.length > 0
                    readonly property real part: known ? Math.min(1, band.player.position / band.player.length) : 0
                    Rectangle { y: 21; width: parent.width; height: root.hair; color: root.ink }
                    Rectangle { y: 20; width: parent.width * parent.part; height: 3; color: root.ink }
                    Rectangle { visible: parent.known; x: parent.part * (parent.width - width); y: 9; width: 11; height: 26; color: root.ink }
                    MouseArea { anchors.fill: parent; enabled: parent.known && band.player.canSeek; onClicked: event => band.player.position = band.player.length * event.x / width }
                }
                Label { visible: !!band.player; x: 204; y: 246; text: Media.time.split(" / ")[0] }
                Label { visible: !!band.player; anchors.right: parent.right; y: 246; text: Media.time.split(" / ")[1] ?? "" }
            }

            // on the spine
            Tate { x: jacket.x + root.spine + 62 - width / 2; y: 34; size: 44; gap: 0.18; text: "第" + Words.numeral(Words.week(clock.date)) + "週"; color: root.ink }

            // on the back: the date as a real bar code (Code 39). While a song plays its bars are as high as the last five seconds were loud.
            Item {
                id: code
                readonly property real k: width / 417
                readonly property real high: Lyrics.here ? 52 : 202       // the words of the song stand over low bars
                x: jacket.x + root.back + 48; y: 42
                width: root.flap - root.back - 96
                Repeater {
                    model: Words.bars(Qt.formatDate(clock.date, "yyyyMMdd"))
                    Rectangle {
                        required property var modelData
                        required property int index
                        x: modelData[0] * code.k
                        width: modelData[1] * code.k
                        height: Media.playing ? Math.round(8 + (code.high - 8) * Math.sqrt(Media.wave[Math.floor(index * 64 / 50)])) : code.high
                        y: 202 - height
                        color: root.ink
                    }
                }
                Column {
                    visible: Lyrics.here
                    y: -6
                    width: parent.width
                    spacing: 14
                    Verse { t: root.t; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 2; lineHeight: 0.92; text: Lyrics.line || "⁂"; color: root.ink; font.pixelSize: Math.max(32, Math.min(40, 2700 / text.length)) }
                    Verse { t: root.t; visible: Lyrics.line; width: parent.width; text: Lyrics.next; color: root.ink; font.pixelSize: 24 }
                }
                Label { y: 222; text: Qt.formatDate(clock.date, "yyyy MM dd"); font.letterSpacing: 5 }
                Label { anchors.right: parent.right; y: 222; text: Media.playing ? "how loud, the last five seconds" : "today, as a bar code" }
            }

            // on the flap: how loud, who plays, the keys
            Column {
                x: jacket.x + root.flap + 44; y: 30
                width: 400
                Mixer { t: root.t; c: root.printed; node: Audio.speaker; label: "volume" }
                Label { visible: !Audio.speaker; height: 40; verticalAlignment: Text.AlignVCenter; text: "no speaker" }
                Item { width: 1; height: 26 }
                Label { text: "// played by"; font { pixelSize: 16; letterSpacing: 1.3 } }
                Item { width: 1; height: 10 }
                Flow {
                    width: parent.width; height: 72
                    spacing: 8
                    Repeater {
                        model: Mpris.players.values.slice(0, 6)
                        Key { required property var modelData; t: root.t; hair: root.hair; ink: root.ink; faint: root.ink; back: root.t.dark.obi; button: true; strong: modelData === band.player; key: Notifs.clean(modelData.identity, 14).toLowerCase(); onClicked: Media.chosen = modelData.dbusName }
                    }
                    Serif { t: root.t; visible: !band.player; topPadding: 0; text: "no player is open"; color: root.ink; font { pixelSize: 24; italic: true } }
                }
                Row {
                    topPadding: 28
                    spacing: 16
                    Key { t: root.t; hair: root.hair; ink: root.ink; faint: root.ink; key: "← →"; label: "month" }
                    Key { visible: !!band.player; t: root.t; hair: root.hair; ink: root.ink; faint: root.ink; key: "space"; label: Media.playing ? "pause" : "play" }
                    Key { t: root.t; hair: root.hair; ink: root.ink; faint: root.ink; key: "esc"; label: "close" }
                }
            }
            Repeater {
                model: [root.spine, root.back, root.flap]
                Rectangle { required property real modelData; x: jacket.x + modelData; width: root.hair; height: band.height; color: root.ink }
            }
            Dashes { y: 327; width: parent.width; color: root.ink }
        }
    }
}
