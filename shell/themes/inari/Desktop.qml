import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import "cut.js" as Shapes

// One stroke of her blade slices the screen: over it the picture with the hour, under it the city of the game, where she stands
// on the bar. With a window open only the picture is left, and the frames.
PanelWindow {
    id: root
    required property var t
    required property var modelData
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    readonly property bool shown: Windows.bare.includes(modelData?.name)
    readonly property bool ready: wall.status !== Image.Loading
    readonly property real unit: Math.min(height / 1440, width / 2000)      // as the bar
    readonly property bool tall: height > width
    readonly property string pieces: Themes.pictures + "inari/pieces/"

    // ---- the picture. What theme.json says of it is measured on 2560x1440.
    readonly property var about: t.hung[Look.light ? "light" : "dark"]
    // How large it is drawn, and where it begins: it fills the screen, and what is cut off is not the face.
    readonly property real grown: Math.max(width / Math.max(1, wall.implicitWidth), height / Math.max(1, wall.implicitHeight))
    readonly property real wallW: wall.implicitWidth * grown
    readonly property real wallH: wall.implicitHeight * grown
    readonly property real wallX: Math.round(Math.max(width - wallW, Math.min(0, width / 2 - wallW * (about.mid ?? 1280) / 2560)))
    readonly property real wallY: Math.round(Math.max(height - wallH, Math.min(0, height * 0.45 - wallH * (about.eye ?? 0.45))))
    readonly property bool mine: Themes.sourceOf("Clock", Themes.now) === t.id      // a mix can bring the clock of another theme

    screen: modelData
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "aryshell-desktop"
    color: c.bg

    Hung { id: wall; t: root.t; x: root.wallX; y: root.wallY; width: root.wallW; height: root.wallH; sourceSize.width: Math.ceil(Math.max(root.modelData?.width ?? 0, (root.modelData?.height ?? 0) * 16 / 9)) }

    Rectangle {
        visible: root.shown && root.tall
        y: (page.cut(0) - 1300) * root.unit; width: root.width; height: root.height - y
        gradient: Gradient { GradientStop { position: 0; color: "#000a0507" } GradientStop { position: 0.3; color: "#b80a0507" } GradientStop { position: 0.6; color: "#e00a0507" } }
    }
    Item {
        id: page
        visible: root.shown
        width: root.width / root.unit; height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        // On an upright screen the words lie on a shade over the lower part of the figure.
        readonly property bool inked: root.about.words === "ink" && !root.tall
        readonly property color ink: page.inked ? "#1c0d10" : "#f1ee7a"
        readonly property color rest: page.inked ? "#1c0d10" : "#f4ece2"
        readonly property color shade: page.inked ? "#90fff2d8" : "#a0000000"
        readonly property bool rightSide: !root.tall && root.about.side === "right"
        readonly property real edge: rightSide ? width - 760 : 104
        // The cut: from the left edge down there to the right edge up here.
        readonly property real low: height - (root.tall ? 420 : 208)
        readonly property real rise: root.tall ? 0.09 : 0.118
        function cut(x) { return low - rise * x }

        // The hour stands behind the figure, if the picture brings her cut out.
        Loader {
            active: Look.shows("clock")
            x: root.mine ? page.edge - 24 : page.edge; y: root.tall ? page.cut(0) - 800 : 30
            sourceComponent: root.mine ? numbers : other
            Component { id: numbers; Item { width: 560; height: 740; Part { name: "Clock"; width: 520; height: 740; props: Themes.sourceOf("Clock", Themes.next ?? Themes.now) === root.t.id ? { dye: Qt.binding(() => page.ink), flat: Qt.binding(() => root.tall), size: Qt.binding(() => root.tall ? 270 : 430) } : {} } } }
            Component { id: other; Item { width: 560; height: 700; Part { name: "Clock"; fit: true; width: 520; height: 640 } } }
            MouseArea { anchors.fill: parent; onClicked: Busy.toggle("dashboard") }
        }
    }
    Image {
        x: root.wallX; y: root.wallY; width: root.wallW; height: root.wallH
        visible: root.shown && !root.tall && !!root.about.front
        source: root.about.front ? root.pieces + root.about.front : ""
        sourceSize.width: wall.sourceSize.width
        asynchronous: true
    }
    Item {
        id: stage
        visible: root.shown
        width: page.width; height: page.height
        scale: root.unit
        transformOrigin: Item.TopLeft

        Column {
            visible: Look.shows("clock")
            x: page.edge; y: root.tall ? page.cut(0) - 480 : 756
            spacing: 14
            Big { t: root.t; size: 56; text: Settings.date(clock.date, "dddd d MMMM"); color: page.ink; style: Text.Outline; styleColor: page.shade; MouseArea { anchors.fill: parent; onClicked: Busy.toggle("dashboard") } }
            Row {
                spacing: 4
                Repeater {
                    model: 7
                    Item {
                        id: day
                        required property int index
                        readonly property bool here: index === Settings.column(clock.date)
                        width: 62; height: 48
                        Slab { anchors.centerIn: parent; width: day.here ? 74 : 60; height: day.here ? 48 : 40; lean: 14; lit: day.here; fill: day.here ? "#e0202c" : "transparent"; ink: page.inked ? "#9a6a3a" : "#c07a72"; thick: day.here ? 0 : 2 }
                        Say { t: root.t; anchors.centerIn: parent; size: day.here ? 28 : 24; text: Settings.weekdays[day.index][0].toUpperCase(); color: day.here ? "#ffffff" : page.rest; opacity: day.here ? 1 : 0.8 }
                    }
                }
            }
        }
        DeskTodo { visible: Look.shows("todo"); x: page.edge; y: root.tall ? page.cut(0) - 300 : 926; t: root.t; c: root.c; ink: page.inked ? "#b80f1b" : "#ffffff"; rest: page.rest; due: page.inked ? "#b80f1b" : "#ff7a80"; shade: page.shade; onOpened: Busy.toggle("dashboard", "plan") }
        Text {
            visible: !root.tall
            x: page.rightSide ? 60 : page.width - 60 - width; y: 540
            text: "稲\n荷"
            color: "#ffffff"
            lineHeightMode: Text.FixedHeight; lineHeight: 142
            font { family: "Yuji Boku"; pixelSize: 138 }
            style: Text.Outline; styleColor: page.inked ? "#1c0d10" : "#a00a14"
        }

        // ---- under the cut
        Item {
            readonly property real angle: Math.atan(page.rise) * 180 / Math.PI
            y: page.low
            rotation: -angle
            transformOrigin: Item.TopLeft
            Item {
                x: -600; width: page.width + 1200; height: page.height
                clip: true
                Item {
                    x: 600
                    rotation: parent.parent.angle
                    transformOrigin: Item.TopLeft
                    Image {
                        y: page.height - 42 - height - page.low
                        width: Math.max(page.width, 2560); height: width * 733 / 2560
                        smooth: false
                        source: root.shown ? root.pieces + (Look.light ? "city-light.png" : "city.png") : ""
                        asynchronous: true
                    }
                    Rectangle { y: page.height - 42 - page.low; width: page.width; height: 60; color: root.c.ground }
                }
            }
        }
        Slash { x1: -300; y1: page.cut(-300); x2: page.width + 440; y2: page.cut(page.width + 440); thick: 13 }
        Slash { x1: 0; y1: page.cut(0) + 24; x2: page.width * 0.6; y2: page.cut(page.width * 0.6) + 5; thick: 4; glow: false; heart: false }
        Item {
            y: page.low
            rotation: -Math.atan(page.rise) * 180 / Math.PI
            transformOrigin: Item.TopLeft
            Cut { path: Shapes.sparks(page.width, 46, 130, 7); fill: "#ff6a50" }
            Cut { path: Shapes.sparks(page.width, 46, 130, 7, true); fill: "#ffe9c0" }
        }
        Star { x: page.width * 0.734; y: page.cut(x); r: 130 }
        Repeater {
            model: root.tall ? [] : [[2440, 830, 0.8, 20], [2330, 500, 0.6, -40], [56, 740, 0.7, 60], [690, 890, 0.7, 110], [1010, 1190, 0.8, 40], [560, 70, 0.8, 80], [1700, 1170, 1, -30]]
            Cut { required property var modelData; x: modelData[0] * page.width / 2560; y: modelData[1]; scale: modelData[2]; rotation: modelData[3]; transformOrigin: Item.TopLeft; path: Shapes.leaf(); fill: "#d81824" }
        }
        // She waits on the bar while nothing is open.
        Image { x: page.width * 0.22; y: page.height - 42 - height; width: 147; height: 186; smooth: false; source: root.shown ? root.pieces + "stand.png" : "" }
        DeskSong { visible: Look.shows("music") && !!Media.player; x: root.tall ? 60 : Math.round((page.width - 880) / 2) - 30; y: page.height - (root.tall ? 340 : 276); t: root.t; c: root.c; onOpened: Busy.toggle("dashboard", "media") }
        DeskMachine { visible: Look.shows("machine"); x: page.width - width - 30; y: page.height - 42 - height + 6; t: root.t; c: root.c; onClicked: Busy.toggle("dashboard") }
    }

    // With windows the picture steps back.
    Rectangle { visible: !root.shown; anchors.fill: parent; color: root.c.bg; opacity: Look.light ? 0.1 : 0.25 }
    Frames { t: root.t; c: root.c; screen: root.modelData; window: root }
    SystemClock { id: clock; precision: SystemClock.Hours }
}
