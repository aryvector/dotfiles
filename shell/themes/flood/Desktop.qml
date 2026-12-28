import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services

// The opening titles: the picture with the hour cut out of its figure, the frames of the windows, and while no window is open
// the credits: the day, what is to do, the song, the machine.
PanelWindow {
    id: root
    required property var t
    required property var modelData
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    readonly property bool shown: Windows.bare.includes(modelData?.name)
    readonly property bool ready: wall.status !== Image.Loading
    readonly property real unit: Math.min(height / 1440, width / 2000)      // as the bar
    readonly property bool tall: height > width

    // ---- the picture. What theme.json says of it is measured on 2560x1440.
    readonly property var about: t.hung[Look.light ? "light" : "dark"]
    readonly property string file: wall.source
    // How large it is drawn, and where it begins: it fills the screen, and what is cut off is not the face.
    readonly property real grown: Math.max(width / Math.max(1, wall.implicitWidth), height / Math.max(1, wall.implicitHeight))
    readonly property real wallW: wall.implicitWidth * grown
    readonly property real wallH: wall.implicitHeight * grown
    readonly property real wallX: Math.round(Math.max(width - wallW, Math.min(0, width / 2 - wallW * (about.mid ?? 1280) / 2560)))
    readonly property real wallY: Math.round(Math.max(height - wallH, Math.min(0, height * 0.45 - wallH * (about.eye ?? 0.45))))
    readonly property real scaleOf: Math.max(wallW / 2560, wallH / 1440)      // of one of those pixels
    // Where the hour is cut out: only if all of it is on the screen and above the words.
    readonly property var spot: { const s = about.clock; return s ? { x: wallX + wallW / 2 + (s[0] - s[2] / 2 - 1280) * scaleOf, y: wallY + wallH / 2 + (s[1] - s[3] / 2 - 720) * scaleOf, w: s[2] * scaleOf, h: s[3] * scaleOf } : null }
    readonly property bool cut: !!spot && spot.x > 0 && spot.y > 0 && spot.x + spot.w < width && spot.y + spot.h * 1.2 < height - (tall ? 640 : 64) * unit
    readonly property bool mine: Themes.sourceOf("Clock", Themes.now) === t.id      // a mix can bring the clock of another theme
    // What our clock is told. While the theme changes it can be another one's, which knows none of it.
    function told(props) { return Themes.sourceOf("Clock", Themes.next ?? Themes.now) === t.id ? props : {} }

    screen: modelData
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "aryshell-desktop"
    color: c.ink

    Hung { id: wall; t: root.t; x: root.wallX; y: root.wallY; width: root.wallW; height: root.wallH; sourceSize.width: Math.ceil(Math.max(root.modelData?.width ?? 0, (root.modelData?.height ?? 0) * 16 / 9)) }
    // It is a part of the picture, so it stays behind the windows.
    Loader {
        active: Look.shows("clock") && root.mine && root.cut
        x: root.spot?.x ?? 0; y: root.spot?.y ?? 0
        width: root.spot?.w ?? 0; height: root.spot?.h ?? 0
        sourceComponent: Part { name: "Clock"; props: root.told({ own: false, core: Qt.binding(() => root.c.core), wide: Qt.binding(() => root.spot?.w ?? 1), high: Qt.binding(() => root.spot?.h ?? 1) }) }
        MouseArea { anchors.fill: parent; onClicked: Busy.toggle("dashboard") }
    }
    Frames { t: root.t; c: root.c; screen: root.modelData; window: root }

    // Upright the figure fills the width: the words stand on black ground at its feet then.
    Item {
        id: page
        visible: root.shown
        width: root.width / root.unit; height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        readonly property bool plate: !root.tall && !!root.about.plate      // no colour reads on this picture: black paper under the words
        readonly property bool black: root.tall || plate
        readonly property color ink: black ? root.c.onGround : root.c.sky
        readonly property color due: black ? root.c.groundHot : root.c.skyHot
        readonly property color rest: black ? root.c.groundCard : root.c.ink
        readonly property bool rightSide: !root.tall && root.about.side === "right"
        // A figure may reach under the other side: that needs the other colour there, or the machine stands under the song.
        readonly property bool under: !root.tall && root.about.far === "under"
        readonly property color far: !root.tall && root.t.floods[root.about.flood].words[root.about.far]?.sky || ink
        readonly property real edge: rightSide ? width - 670 : 70

        Item {
            visible: root.tall
            x: -10; y: parent.height - 640; width: parent.width + 20; height: 650
            Sheet { anchors.fill: parent; fill: root.c.ground; off: 9; seed: 5 }
            Grain { anchors.fill: parent; much: 0.4 }
        }
        component Plated: Item {
            required property Item under
            property real low: 0     // empty room at the top that the plate leaves out
            visible: page.plate && under.visible && under.height > 0
            x: under.x - 34; y: under.y - 24 + low; width: under.width + 68; height: under.height + 44 - low
            Sheet { anchors.fill: parent; fill: root.c.ground; off: 5; seed: Math.round(parent.width) }
            Grain { anchors.fill: parent; much: 0.4 }
        }
        Plated { under: day }
        Plated { under: words }
        Plated { under: machine; low: 110 }     // a flame at its highest burns out of the plate
        Column {
            id: day
            x: page.edge; y: root.tall ? page.height - 596 : 88
            MouseArea { parent: day.parent; x: day.x; y: day.y; width: day.width; height: day.height; onClicked: Busy.toggle("dashboard") }
            Loader {
                active: Look.shows("clock") && !(root.mine && root.cut)
                visible: active
                sourceComponent: root.mine ? numbers : other
                Component { id: numbers; Item { width: 480; height: 170; Part { name: "Clock"; width: 480; height: 150; props: root.told({ own: false, flat: true, dye: Qt.binding(() => page.ink), wide: 480, high: 150 }) } } }
                Component { id: other; Item { width: 480; height: 260; Part { name: "Clock"; fit: true; width: 480; height: 240 } } }
            }
            // Under an hour of its own there is one line for the day, or the song would reach the ground.
            Title { visible: Look.shows("clock"); t: root.t; size: root.cut ? 76 : 43; wild: 0.8; text: Settings.date(clock.date, root.cut ? "dddd" : "dddd d MMMM").toLowerCase(); ink: page.ink }
            Big { visible: Look.shows("clock") && root.cut; t: root.t; size: 42; text: Settings.date(clock.date, "d MMMM").toLowerCase(); color: page.ink }
        }
        Column {
            id: words
            x: page.edge
            y: (page.plate ? 40 : 0) + Math.max(root.tall ? page.height - 430 : 344, day.y + day.height + 30)
            spacing: 26
            DeskTodo { visible: Look.shows("todo"); t: root.t; c: root.c; ink: page.ink; due: page.due; onOpened: Busy.toggle("dashboard", "plan") }
            Loader { active: !root.tall; sourceComponent: song }
        }
        Loader { active: root.tall; x: 740; y: page.height - 596; sourceComponent: song }
        Component { id: song; DeskSong { visible: Look.shows("music") && !!Media.player; t: root.t; c: root.c; ink: page.ink; rest: page.rest; onOpened: Busy.toggle("dashboard", "media") } }
        DeskMachine {
            id: machine
            visible: Look.shows("machine")
            t: root.t; c: root.c
            x: page.under ? page.edge - 14 : page.rightSide ? 40 : page.width - width - 26
            y: root.tall ? page.height - 560 : page.under ? page.height - 494 : 536
            ink: page.far
            onClicked: Busy.toggle("dashboard")
        }
    }
    SystemClock { id: clock; precision: SystemClock.Hours }
}
