import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "skin.js" as Skin

// The dashboard: five pages behind five words, drawn like the desktop. Everything on the right leans as one sheet,
// what is read stands upright. Super+Shift+X or a click on the clock opens it.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var s: Skin.of(t, Look.light)
    readonly property var c: s.now
    readonly property real unit: Math.min(screen.height / 1440, screen.width / 2560)
    readonly property real wide: screen.width / unit
    readonly property real rise: (screen.height / unit - 1440) / 2      // the room above and below on a screen that is less wide
    property int page: Math.max(0, pages.findIndex(page => page[0] === Busy.part))
    property real openedAt: Date.now()
    readonly property var pages: [["overview", "概要"], ["plan", "予定"], ["media", "音楽"], ["performance", "性能"], ["workspaces", "作業"]]

    function leave() { if (Busy.sheet === "dashboard") Busy.sheet = "" }      // not the one that comes after it
    function turn(by) { page = (page + by + 5) % 5 }

    screen: bar.screen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins.top: 56 * Math.min(screen.height / 1440, screen.width / 2000)      // the bar
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-dashboard"
    HyprlandFocusGrab { active: true; windows: [root, root.bar]; onCleared: root.leave() }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "dashboard" } }

    Item {
        id: face
        y: root.rise * root.unit - root.margins.top
        width: root.wide
        height: 1440
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => {
            const n = event.key - Qt.Key_1;
            event.accepted = true;
            if (event.key === Qt.Key_Escape) root.leave();
            else if (n >= 0 && n < 5) root.page = n;
            else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab) root.turn(1);
            else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab) root.turn(-1);
            else if (event.key === Qt.Key_Left || event.key === Qt.Key_Right) content.item?.turn?.(event.key === Qt.Key_Left ? -1 : 1);
            else if (event.text === "+") content.item?.add?.();
            else if (event.key === Qt.Key_Space && Media.player) Media.player.togglePlaying();
            else event.accepted = false;
        }

        Rectangle { y: -root.rise; width: parent.width; height: 1440 + 2 * root.rise; color: root.c.bg }
        MouseArea { anchors.fill: parent; onWheel: event => root.turn(event.angleDelta.y < 0 ? 1 : -1) }

        Slant {
            lean: 0.1405
            x: 100; y: 120
            width: time.width; height: 250
            Row {
                id: time
                Repeater {
                    model: [Settings.hour(clock.date), ":", Qt.formatTime(clock.date, "mm")]
                    Display { required property string modelData; t: root.s; text: modelData; font.pixelSize: 250; color: modelData === ":" ? root.c.accText : root.c.fg }
                }
            }
        }
        SystemClock { id: clock; precision: SystemClock.Minutes }

        // the slab in the corner
        Item {
            NumberAnimation on x { from: 600; to: 0; duration: Look.motion === "none" ? 0 : 120; easing.type: Easing.OutQuad }
            Slant {
                x: root.wide - 40; y: -root.rise; width: 700; height: 1440 + 2 * root.rise
                Rectangle { x: -92; width: 46; height: parent.height; antialiasing: true; color: root.c.deep }
                Rectangle { x: -128; width: 10; height: parent.height; antialiasing: true; color: root.c.fg }
                Rectangle { anchors.fill: parent; antialiasing: true; color: root.c.slab }
            }
        }

        // the five words
        Item {
            y: 420
            Slant {
                x: -80; y: 132 * root.page
                width: 800; height: 116
                Behavior on y { NumberAnimation { duration: Look.motion === "none" ? 0 : 90 } }
                Rectangle { anchors.fill: parent; antialiasing: true; color: root.c.acc }
            }
            Repeater {
                model: root.pages
                Item {
                    id: word
                    required property var modelData
                    required property int index
                    readonly property color ink: index === root.page ? root.c.black : root.c.fg
                    y: 132 * index
                    Mono { t: root.s; x: 60; y: 12; text: "0" + (word.index + 1); color: word.index === root.page ? root.c.black : root.c.muted; font.pixelSize: 16 }
                    Slant {
                        lean: 0.1405
                        x: 104; y: 14
                        width: name.implicitWidth; height: 88
                        Display { id: name; t: root.s; text: word.modelData[0]; font.pixelSize: 88; color: word.ink }
                        Text { anchors { left: parent.right; leftMargin: 10; bottom: parent.bottom } text: word.modelData[1]; color: word.ink; font { family: "Noto Sans CJK JP"; weight: Font.Black; pixelSize: 24 } }
                    }
                    MouseArea { width: 640; height: 118; onClicked: root.page = word.index }
                }
            }
        }
        Verse { visible: Lyrics.here; x: 104; y: 1100; width: 560; lines: 3; t: root.s; ink: root.c.fg; faint: root.c.muted }
        Row {
            x: 60; y: 1340
            spacing: 28
            Repeater {
                model: [["1 … 5", "page"], ...(root.page === 1 ? [["← →", "month"], ["+", "to do"]] : []), ["esc", "close"]]
                Row {
                    id: hint
                    required property var modelData
                    spacing: 10
                    Slant {
                        width: key.implicitWidth + 18; height: 24
                        Rectangle { anchors.fill: parent; antialiasing: true; color: root.c.fg }
                        Mono { id: key; t: root.s; up: true; anchors.centerIn: parent; text: hint.modelData[0]; color: root.c.bg; font.bold: true }
                    }
                    Mono { t: root.s; anchors.verticalCenter: parent.verticalCenter; text: hint.modelData[1]; color: root.c.muted }
                }
            }
        }

        Slant {
            id: sheet
            x: 846; y: 120
            width: root.wide - 1130; height: 1250
            Item {
                width: parent.width; height: parent.height
                NumberAnimation on x { from: 1500; to: 0; duration: Look.motion === "none" ? 0 : 180; easing { type: Easing.OutBack; overshoot: 0.5 } }
                Loader {
                    id: content
                    anchors.fill: parent
                    function load() { setSource(["Overview", "Plan", "Listen", "Load", "Teams"][root.page] + ".qml", { t: root.s }) }
                    Component.onCompleted: load()
                    Connections { target: content.item; ignoreUnknownSignals: true; function onDone() { face.forceActiveFocus() } }
                    Connections { target: root; function onPageChanged() { content.asynchronous = true; content.load(); settle.restart() } }
                    NumberAnimation { id: settle; target: content; property: "anchors.leftMargin"; from: 60; to: 0; duration: Look.motion === "none" ? 0 : 120; easing.type: Easing.OutQuad }
                }
            }
        }
    }
}
