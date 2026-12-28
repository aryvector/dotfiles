import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// The frozen desktop: the picture, the frames of the windows on it, and while no window is open the moon as a clock, the places
// at the left and three small windows.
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
    readonly property var about: t.pictures[decodeURIComponent(Look.picture("coldboot")).split("/").pop()] ?? ({})
    // How large it is drawn, and where it begins: it fills the screen, and what is cut off is not the face.
    readonly property real grown: Math.max(width / Math.max(1, wall.implicitWidth), height / Math.max(1, wall.implicitHeight))
    readonly property real wallW: wall.implicitWidth * grown
    readonly property real wallH: wall.implicitHeight * grown
    readonly property real wallX: Math.round(Math.max(width - wallW, Math.min(0, width / 2 - wallW * (about.mid ?? 1280) / 2560)))
    readonly property real wallY: Math.round(Math.max(height - wallH, Math.min(0, height * 0.36 - wallH * (about.eye ?? 0.36))))
    readonly property real scaleOf: Math.max(wallW / 2560, wallH / 1440)      // of one of those pixels
    // The marks of the clock stand a little outside the rim.
    readonly property var moon: about.moon ? ({ x: wallX + wallW / 2 + (about.moon[0] - 1280) * scaleOf, y: wallY + wallH / 2 + (about.moon[1] - 720) * scaleOf, r: about.moon[2] * 1.07 * scaleOf }) : null
    // It can be the clock where the hands have room in it on the screen.
    readonly property bool clear: !!moon && [moon.x, moon.y - 46 * unit, width - moon.x, height - 48 * unit - moon.y].every(far => far > 0.84 * moon.r)
    readonly property bool mine: Themes.sourceOf("Clock", Themes.now) === "coldboot"      // a mix can bring the clock of another theme

    // ---- the small windows, also for the buttons of the lower panel: [name, title, drawing]
    readonly property var small: [["music", "Music", "s-vol"], ["today", "Today", "page"], ["machine", "Machine", "computer"]].filter(one => Look.shows(one[0]))
    property string front: "music"        // the one in use
    property var away: []                 // put away: the panel brings it back
    function press(name) {
        if (away.includes(name)) away = away.filter(one => one !== name);
        else if (front === name) return put(name);
        front = name;
    }
    function put(name) { away = [...away, name]; if (front === name) front = small.map(one => one[0]).find(one => !away.includes(one)) ?? "" }
    property point pointer                // for the eyes in the bar

    screen: modelData
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "aryshell-desktop"
    color: "#0b1440"

    Image { id: wall; x: root.wallX; y: root.wallY; width: root.wallW; height: root.wallH; source: Look.picture("coldboot"); sourceSize.width: Math.ceil(Math.max(root.modelData?.width ?? 0, (root.modelData?.height ?? 0) * 16 / 9)); asynchronous: true }
    HoverHandler { onPointChanged: root.pointer = point.position }
    // It stands still as soon as there is any window.
    Snow { anchors.fill: parent; visible: Look.shows("snow"); falls: Look.motion === "full" && !Busy.on && Windows.empty.includes(root.modelData?.name) }
    // Icicles hang from the bar where no window stands below it.
    Repeater {
        model: {
            const spans = [];
            let x = 0;
            for (const [, left, top, wide] of frames.visible ? frames.frames.filter(f => f[2] - (root.screen?.y ?? 0) < 150 * root.unit).sort((a, b) => a[1] - b[1]) : []) {
                spans.push([x, left - (root.screen?.x ?? 0) - 16 - x]);
                x = Math.max(x, left - (root.screen?.x ?? 0) + wide + 16);
            }
            return [...spans, [x, root.width - x]].filter(span => span[1] > 80);
        }
        Item {
            required property var modelData
            x: modelData[0]; y: 46 * root.unit; width: modelData[1]; height: 50 * root.unit
            clip: true
            Hangs { x: -parent.x; width: root.width / root.unit; scale: root.unit; transformOrigin: Item.TopLeft }
        }
    }
    Frames { id: frames; t: root.t; c: root.c; screen: root.modelData; window: root }

    Item {
        visible: root.shown && Look.shows("clock")
        x: root.moon?.x ?? 0; y: root.moon?.y ?? 0
        scale: (root.moon?.r ?? 472) / 472
        transformOrigin: Item.TopLeft
        Loader { active: root.mine && root.clear; sourceComponent: Part { name: "Clock"; x: -492; y: -492; width: 984; height: 984; props: ({ own: false, gap: root.about.gap ?? [0, 0] }) } }
    }

    Item {
        id: page
        visible: root.shown
        width: root.width / root.unit; height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        readonly property bool leftSide: root.about.side === "left"
        readonly property real edge: leftSide ? 220 : width - 32        // of the small windows
        function at(wide) { return leftSide ? edge : edge - wide }

        Folders { id: folders }
        Column {
            visible: Look.shows("icons")
            x: 28; y: 88
            spacing: 20
            Repeater {
                model: ["computer", "home", "music", "trash"]
                MouseArea {
                    id: icon
                    required property string modelData
                    width: 168; height: 132
                    hoverEnabled: true
                    onClicked: folders.open(modelData)
                    Art { id: thing; anchors.horizontalCenter: parent.horizontalCenter; name: folders.of(icon.modelData)[1] }
                    Rectangle { visible: icon.containsMouse; anchors.centerIn: said; width: said.width + 16; height: 38; color: "#17245a" }
                    Label { id: said; anchors.horizontalCenter: parent.horizontalCenter; y: 84; t: root.t; text: icon.modelData }
                }
            }
        }

        component Small: Item {
            property string what
            default property alias content: inside.data
            visible: Look.shows(what)
            Item { id: inside; width: parent.width; height: parent.height; visible: !root.away.includes(parent.what) }      // the others keep their place
            TapHandler { onPressedChanged: if (pressed) root.front = parent.what }
        }
        function keys(name, part) { return [["min", () => root.put(name)], ["max", () => Busy.toggle("dashboard", part)], ["close", () => root.put(name)]] }

        // From the top: the clock where no moon is one, the machine, what is to do. The song at the bottom.
        Column {
            x: page.at(476); y: 84
            width: 476
            spacing: 40
            Loader {
                anchors.right: parent.right
                active: Look.shows("clock") && !(root.mine && root.clear)
                visible: active
                sourceComponent: root.mine ? dial : other
                Component { id: dial; Dial { t: root.t; c: root.c } }
                Component { id: other; Part { name: "Clock"; fit: true; width: 476; height: 380 } }
            }
            Small { what: "machine"; width: 476; height: machine.height; DeskMachine { id: machine; t: root.t; c: root.c; active: root.front === "machine"; buttons: page.keys("machine", "") } }
            Small { what: "today"; width: 476; height: today.height; DeskToday { id: today; t: root.t; c: root.c; active: root.front === "today"; buttons: page.keys("today", "plan"); onOpened: Busy.toggle("dashboard", "plan") } }
        }
        Small { what: "music"; x: page.at(596); y: page.height - 48 - 24 - 276; width: 596; height: 276; DeskMusic { t: root.t; c: root.c; active: root.front === "music"; buttons: page.keys("music", "media") } }
    }
}
