import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "Words.js" as Words

// The jacket of the book on a screen without windows. With a window there it is the page the windows stand on: its
// running head, the thumb index on the right edge and a ribbon in the window in front. Nothing in it runs then.
PanelWindow {
    id: root
    required property var t
    required property var modelData
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property bool shown: Windows.bare.includes(modelData?.name)
    readonly property var monitor: Hyprland.monitors.values.find(m => m.name === modelData?.name) ?? null
    readonly property var here: Windows.teams.find(s => s.id === Windows.idOf(monitor?.activeWorkspace)) ?? null
    readonly property bool ready: picture.status !== Image.Loading

    screen: modelData
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    // Not the background: a wallpaper program may be there, in front of us.
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "aryshell-desktop"
    color: c.bg

    // For the check scripts.
    IpcHandler {
        target: "desktop"
        enabled: Quickshell.env("ARYSHELL_BENCH") === "1" && root.modelData === Quickshell.screens[0]
        function state(): string {
            return JSON.stringify({ shown: root.shown, weather: Weather.text, cpu: Stats.cpu, title: Media.title, time: Media.time, playing: Media.playing, todo: Todo.rest.length, plan: plan.text, peak: Math.max(...Media.peaks), peaks: Media.peaks });
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.shown }

    Item {
        id: sheet
        width: root.width / scale
        height: root.height / scale
        scale: Math.min(root.height / 1440, root.width / 2000)     // a screen that stands upright is narrow
        transformOrigin: Item.TopLeft

        // ---- the jacket
        Item {
            anchors.fill: parent
            visible: root.shown

            Art { id: picture; y: parent.height - height; width: parent.width; height: 1440; ground: root.c.bg; shift: Look.light ? 520 : 0 }
            Rectangle {
                visible: Look.light && picture.status === Image.Ready
                y: parent.height - height; width: 780; height: 1440
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.667; color: root.c.bg }
                    GradientStop { position: 1; color: "#00f6f4ee" }
                }
            }
            // Without a picture: the name of this theme, as large as the cover allows.
            Item {
                visible: picture.status !== Image.Ready && picture.status !== Image.Loading
                x: parent.width - 1130; y: 96
                width: 860; height: 920
                Rectangle { anchors.fill: parent; color: "transparent"; border { width: 1; color: root.c.rule } }
                Rectangle { anchors { fill: parent; margins: 10 } color: "transparent"; border { width: 1; color: root.c.line } }
                Text {
                    anchors { centerIn: parent; verticalCenterOffset: -20 }
                    text: "帯"
                    color: root.c.fg
                    renderType: Text.QtRendering
                    renderTypeQuality: Text.VeryHighRenderTypeQuality
                    font { family: "Noto Serif CJK JP"; weight: Font.Medium; pixelSize: 660 }
                }
            }

            Mono {
                t: root.t; x: 120; y: 92
                textFormat: Text.StyledText
                text: Quickshell.env("USER") + `/index<font color="${root.c.acc}">_</font>`
                color: root.c.fg
                font.pixelSize: 22
            }
            Part { name: "Clock"; fit: true; visible: Look.shows("clock"); x: 104; y: 196; width: 960; height: 400 }
            Rectangle { visible: Look.shows("plan"); x: 120; y: 690; width: 900; height: 1; color: root.c.rule }
            Serif {
                id: plan
                t: root.t
                visible: Look.shows("plan")
                x: 120; y: 724; width: 900; height: 52
                text: Todo.next ? "Next: " + Todo.next.what + ", " + Words.when(Todo.next, clock.date, Settings.time(Todo.next.when)) + "." : "Nothing planned. The page is yours."
                color: root.c.fg
                font { pixelSize: 38; italic: true }
            }
            Mono {
                t: root.t; x: 120; y: Look.shows("plan") ? 788 : 700
                text: Settings.date(clock.date, "dddd d MMMM yyyy").toLowerCase() + " · week " + Words.week(clock.date)
                color: root.c.muted
            }
            Tate { visible: Look.shows("date"); x: 1250; y: 127; text: Words.day(clock.date); color: root.c.fg }
            Tate {
                visible: Look.shows("date")
                x: 1158; y: 136
                size: 34; gap: 0.3; weight: Font.Normal
                text: Words.weekday(clock.date) + (Weather.now ? "　" + Words.sky(Weather.now.current.weather_code) : "")
                color: root.c.muted
            }
            // The song's words, with the ribbon at the line that is sung. While only the music plays, the ornament between two chapters.
            Item {
                id: words
                visible: Lyrics.here && Look.shows("music")
                y: 868
                width: 1160
                readonly property string line: Lyrics.line
                onLineChanged: if (visible && root.shown && Look.motion !== "none") turn.restart()
                NumberAnimation { id: turn; target: sung; property: "opacity"; from: 0; to: 1; duration: 240; easing.type: Easing.OutQuad }
                Ribbon { visible: words.line; y: 4; color: root.t.dark.obi }
                Verse {
                    id: sung
                    t: root.t
                    x: 120; width: parent.width - x
                    wrapMode: Text.Wrap; maximumLineCount: 2
                    lineHeight: 0.92
                    text: words.line || "⁂"
                    color: words.line ? root.c.fg : root.c.muted
                    font.pixelSize: Math.max(44, Math.min(52, 4500 / text.length))
                }
                Verse { t: root.t; visible: words.line; x: 120; y: sung.height + 22; width: parent.width - x; text: Lyrics.next; color: root.c.muted; font.pixelSize: 28 }
            }
            Mono {
                t: root.t; x: 120; y: parent.height - 58
                visible: Windows.empty.includes(root.modelData?.name)      // else the strip lies over it
                textFormat: Text.StyledText
                text: [system.name, "hyprland", system.up].filter(s => s).join(" · ") + (Updates.list.length ? ` · <font color="${root.c.acc}">${Updates.list.length} update${Updates.list.length === 1 ? "" : "s"}</font> waiting` : "")
                color: root.c.muted
                font { pixelSize: 16; letterSpacing: 0.6 }
            }
        }
        QtObject {
            id: system
            readonly property string name: /^ID=(.*)$/m.exec(release.text())?.[1].replace(/"/g, "") ?? ""
            property string up
            function read() {
                uptime.reload();
                const minutes = Math.floor(parseFloat(uptime.text()) / 60), d = Math.floor(minutes / 1440), h = Math.floor(minutes / 60) % 24;
                up = minutes >= 0 ? "up " + (d ? `${d} d ${h} h` : h ? `${h} h ${minutes % 60} min` : `${minutes} min`) : "";
            }
        }
        FileView { id: release; path: "/etc/os-release"; blockLoading: true }
        FileView { id: uptime; path: "/proc/uptime"; blockAllReads: true }
        Connections { target: clock; enabled: root.shown; function onDateChanged() { system.read() } }
        Component.onCompleted: system.read()

        // ---- the page under the windows
        Item {
            anchors.fill: parent
            visible: !root.shown
            Serif {
                t: root.t; x: 16; y: 3
                text: root.here ? "Part " + Windows.called(root.here) : ""
                color: root.c.muted
                font { pixelSize: 17; italic: true }
            }
            Mono {
                t: root.t; y: 1
                anchors { right: parent.right; rightMargin: 36 }
                readonly property int count: root.here?.windows.length ?? 0
                text: count === 1 ? "1 chapter" : count + " chapters"
                color: root.c.muted
                font { pixelSize: 16; letterSpacing: 0.6 }
            }
            // Printers' crop marks: where the page would be cut.
            Repeater {
                model: [[8, 26], [parent.width - 30, 26], [8, parent.height - 50], [parent.width - 30, parent.height - 50]]
                Item {
                    required property var modelData
                    required property int index
                    x: modelData[0]; y: modelData[1]
                    Rectangle { x: parent.index % 2 ? 0 : -8; y: 0; width: 8; height: 1; color: root.c.muted }
                    Rectangle { x: 0; y: parent.index > 1 ? 0 : -8; width: 1; height: 8; color: root.c.muted }
                }
            }
            // Each window is the top sheet of a stack: two more edges show below and beside it, as far as the gap allows.
            // The one in front has its edges in ink, and a bookmark that sticks out at the top.
            Repeater {
                model: root.shown ? [] : root.here?.windows ?? []
                Item {
                    id: stack
                    required property var modelData
                    readonly property var w: modelData?.lastIpcObject ?? null
                    readonly property bool front: modelData === Windows.front
                    readonly property real edge: 2 / sheet.scale          // the border Hyprland draws
                    visible: !!w?.at && !w.floating && !w.fullscreen
                    x: ((w?.at?.[0] ?? 0) - (root.monitor?.x ?? 0)) / sheet.scale - edge
                    y: ((w?.at?.[1] ?? 0) - (root.monitor?.y ?? 0)) / sheet.scale - edge
                    width: (w?.size?.[0] ?? 0) / sheet.scale + 2 * edge
                    height: (w?.size?.[1] ?? 0) / sheet.scale + 2 * edge
                    Repeater {
                        model: 2
                        Item {
                            required property int index
                            readonly property real by: 3 * (index + 1)
                            Rectangle { x: parent.by; y: stack.height + parent.by - 1; width: stack.width; height: 1; color: stack.front ? root.c.muted : root.c.dots }
                            Rectangle { x: stack.width + parent.by - 1; y: parent.by; width: 1; height: stack.height; color: stack.front ? root.c.muted : root.c.dots }
                        }
                    }
                    Ribbon { visible: stack.front; hangs: true; rotation: 180; x: 26; y: -9; width: 22; height: 16; color: root.t.dark.obi }
                }
            }
            // Where the windows are is only known when somebody asks.
            Connections {
                target: Hyprland
                enabled: !root.shown
                function onRawEvent(event) {
                    if (["activewindowv2", "openwindow", "closewindow", "movewindowv2", "changefloatingmode", "fullscreen", "workspacev2", "configreloaded"].includes(event.name)) refresh.restart();
                }
            }
            Timer { id: refresh; interval: 30; onTriggered: Hyprland.refreshToplevels() }
        }

        // ---- the thumb index: every window, one glance away, on the fore-edge
        Column {
            id: tabs
            visible: Look.shows("tabs")
            anchors.right: parent.right
            y: 230
            spacing: 10
            Repeater {
                model: Windows.teams
                Rectangle {
                    id: tab
                    required property var modelData
                    readonly property bool on: modelData.id === root.here?.id
                    anchors.right: parent.right
                    width: on || over.containsMouse ? 30 : 25
                    height: 36 + (ticks.count ? 3 + 9 * ticks.count : 0)
                    color: root.c.card
                    border { width: 1; color: on ? root.c.rule : root.c.tab }
                    Rectangle { anchors { right: parent.right; top: parent.top; bottom: parent.bottom; topMargin: 1; bottomMargin: 1 } width: 1; color: root.c.card }
                    Serif { t: root.t; y: 10; anchors.horizontalCenter: parent.horizontalCenter; text: tab.modelData.mark; color: tab.on ? root.c.fg : root.c.muted; font.pixelSize: 17 }
                    Column {
                        y: 34
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 6
                        Repeater {
                            id: ticks
                            model: tab.modelData.windows.slice(0, 12)
                            Rectangle { required property var modelData; width: 16; height: 3; color: modelData === Windows.front && tab.on ? root.c.acc : tab.on ? root.c.fg : root.c.muted }
                        }
                    }
                    MouseArea {
                        id: over
                        anchors.fill: parent
                        hoverEnabled: true
                        // The contents open at this part. When the window switcher is another theme's, the click goes there at once.
                        onClicked: {
                            const s = tab.modelData;
                            if (Themes.sourceOf("WindowSwitcher", Themes.now) === "obi") Hyprland.dispatch(`hl.dsp.event("aryshell contents ${s.id}")`);
                            else Windows.enter(s);
                        }
                    }
                }
            }
        }
    }
}
