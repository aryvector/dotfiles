import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "skin.js" as Skin
import "words.js" as Words

// The breadcrumb: where you are on the left, and at the right the workspaces and the state of the machine as a row of cells.
// On the screen it brings the taskbar at the lower edge with it, in a window of its own.
Rectangle {
    id: root
    required property var t
    property var bar: null                // its window, for what it opens; without one it is only a picture
    property int shown: Windows.currentOn(bar?.screen?.name)
    readonly property var front: Windows.frontOn(bar?.screen?.name)
    property var way: front ? Words.crumbs(Apps.of(front), front.title) : Windows.teams[shown]?.windows.length ? [] : ["desk"]
    readonly property var s: Skin.of(t, Look.light)

    // What gives way when all of it does not fit: 1, only the workspace you are in has a name, and the song and the cells get
    // narrower; 2, no names; 3, the song is not there. The way to the window takes what is left. Only widths that the answer does
    // not change.
    readonly property int level: bar ? [0, 1, 2].find(n => way_.x + Math.min(320, way_.full) + 26 + Marks.sum(spaces, "bare") + (n > 1 ? 0 : Marks.sum(spaces, n ? "own" : "full"))
        + (status.item?.need(n) ?? 0) + end.width <= width) ?? 3 : 0

    height: 50
    color: s.bg

    function enter(team) {
        if (team) Windows.enter(team);
    }

    // The lower edge is how far the song is.
    Rectangle { y: 48; width: parent.width; height: 2; color: Qt.alpha(root.s.fg, 0.16) }
    BarRun { y: 48; height: 2; color: root.s.accText; opacity: root.bar ? 1 : 0 }

    Mono {
        id: brand
        x: 24
        height: 48
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideNone
        s: root.s
        font { pixelSize: 21; letterSpacing: -0.2 }
        textFormat: Text.StyledText
        text: `${Quickshell.env("USER")}<font color="${root.s.accText}">/</font>index<font color="${root.s.accText}">_</font>`
        MouseArea { anchors.fill: parent; enabled: !!root.bar; onClicked: Hyprland.dispatch('hl.dsp.event("aryshell command")') }
    }
    Crumbs {
        id: way_
        readonly property real full: children.reduce((n, part) => n + (part.implicitWidth ?? 0), 0)
        anchors { left: brand.right; leftMargin: 13; verticalCenter: brand.verticalCenter }
        s: root.s
        size: 16
        most: spaces.x - x - 26
        visible: most > 60
        parts: ["", Windows.teams[root.shown] ? root.brief(Windows.called(Windows.teams[root.shown])) : "desk", ...root.way].filter((part, i, all) => i === 0 || part && !(part === "desk" && all.length > 3))
    }
    function brief(text) { return text.length > 20 ? text.slice(0, 18).trim() + "…" : text }

    Row {
        id: spaces
        x: root.width - end.width - status.width - width
        height: 48
        Repeater {
            model: Windows.teams
            Rectangle {
                id: space
                required property var modelData
                required property int index
                readonly property bool on: index === root.shown
                readonly property color ink: on ? root.s.bg : modelData.windows.length ? root.s.fg : root.s.muted
                readonly property bool lone: modelData.id < 0 && name.visible       // a named one needs no letter beside its name
                readonly property real bare: number.implicitWidth + 26
                readonly property real full: name.text ? Math.min(name.implicitWidth, on ? 140 : 86) + 8 : 0
                readonly property real own: on ? full : 0
                width: bare + (name.visible ? full - (lone ? number.implicitWidth + 8 : 0) : 0); height: 48
                color: on ? root.s.accText : over.containsMouse ? Qt.alpha(root.s.fg, 0.16) : "transparent"
                Rectangle { visible: space.index === 0 && !space.on && !!root.bar; width: 1; height: parent.height; color: Qt.alpha(root.s.fg, 0.16) }
                Mono { id: number; s: root.s; visible: !space.lone; x: 13; height: parent.height; verticalAlignment: Text.AlignVCenter; color: space.on ? space.ink : root.s.muted; font.pixelSize: 15; text: space.modelData.mark }
                Mono {
                    id: name
                    s: root.s
                    visible: text && (space.on ? root.level < 2 : root.level < 1)
                    x: space.lone ? 13 : number.x + number.width + 8
                    width: Math.min(implicitWidth, space.on ? 140 : 86); height: parent.height
                    verticalAlignment: Text.AlignVCenter
                    color: space.ink
                    font.pixelSize: 15
                    text: Windows.called(space.modelData).replace(/^\d+ ?/, "")
                }
                MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.enter(space.modelData) }
            }
        }
    }
    Loader {
        id: status
        anchors.right: end.left
        height: 48
        active: !!root.bar
        sourceComponent: Status { s: root.s; bar: root.bar; level: root.level; height: 48 }
    }
    Row {
        id: end
        anchors.right: parent.right
        height: 48
        Mono {
            height: parent.height; verticalAlignment: Text.AlignVCenter
            leftPadding: 15; rightPadding: 9
            s: root.s; color: root.s.muted
            font.pixelSize: 15
            text: Settings.date(clock.date, "ddd d MMM").toLowerCase()
            MouseArea { anchors.fill: parent; enabled: !!root.bar; onClicked: Busy.toggle("dashboard") }
        }
        BarMark { what: "settings"; visible: !!root.bar; from: Qt.resolvedUrl("signs/"); tip: status.item?.tip ?? null; gap: 18; lit: root.s.accText }
        Serif {
            height: parent.height; verticalAlignment: Text.AlignVCenter
            leftPadding: 7; rightPadding: 24
            s: root.s
            font.pixelSize: 33
            text: Settings.time(clock.date)
            MouseArea { anchors.fill: parent; enabled: !!root.bar; onClicked: Busy.toggle("dashboard") }
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    LazyLoader {
        active: !!root.bar
        PanelWindow {
            id: below
            readonly property real unit: Math.min(screen.height / 1440, screen.width / 2000) * 0.8       // 45 of the screen, as the bar
            screen: root.bar.screen
            visible: root.visible
            anchors { left: true; right: true; bottom: true }
            implicitHeight: 56 * unit
            exclusiveZone: Math.round(56 * unit)
            color: "transparent"
            WlrLayershell.namespace: "aryshell-dock"
            Dock { width: below.width / below.unit; height: 56; scale: below.unit; transformOrigin: Item.TopLeft; s: root.s; bar: below }
        }
    }
}
