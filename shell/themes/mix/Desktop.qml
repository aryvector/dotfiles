import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// A dating sim on an old computer: she stands in the scene window before the hour and talks, and the things of the evening lie
// beside it. The light look is the same dark room with a scene by day in it. The idea is that of the Miku Dating Sim theme for
// GRUB, github.com/Thang1191/Miku-Dating-Sim-GRUB-Theme; none of its drawings are in here.
PanelWindow {
    id: root
    required property var t
    required property var modelData
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    readonly property bool shown: Windows.bare.includes(modelData?.name)
    // The scene that hangs: its place and its woman, each in two versions. Any other picture fills the window by itself.
    readonly property string folder: Themes.pictures + "mix/"
    readonly property string picture: decodeURIComponent(Look.picture("mix")).split("/").pop()
    readonly property var scene: t.pictures[picture] ?? null
    readonly property int look: Look.light ? 1 : 0
    // With the launcher or the phone on it the scene takes the whole width, and the things beside it are put away.
    readonly property bool wide: Hyprland.focusedMonitor?.name === modelData?.name && (Command.open || Busy.sheet === "config") && !sheet.tall
    property int at: 0             // which of her lines
    function turn(by) {
        const all = Object.keys(t.pictures), now = all.indexOf(picture);
        Choice.set({ wallpaper: Object.assign({}, Choice.data.wallpaper, { mix: all[(now + by + all.length) % all.length] }) });
    }

    screen: modelData
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "aryshell-desktop"
    color: c.ink

    // Far behind everything a roof at night, no brighter than a watermark.
    Image {
        anchors.fill: parent
        source: root.folder + "place/wall.png"
        fillMode: Image.PreserveAspectCrop
        smooth: false
        asynchronous: true
    }
    Frames { t: root.t; c: root.c; screen: root.modelData; window: root }

    Item {
        id: sheet
        readonly property bool tall: root.height > root.width
        visible: root.shown
        width: root.width / scale
        height: root.height / scale
        scale: tall ? root.width / 1860 : Math.min(root.height / 1440, root.width / 2560)
        transformOrigin: Item.TopLeft

        Item {
            id: page
            width: sheet.tall ? 1860 : 2560; height: sheet.tall ? 2360 : 1440
            x: Math.round((parent.width - width) / 2); y: Math.round((parent.height - height) / 2)

            Win {
                id: window
                t: root.t; c: root.c
                active: true; paper: true
                x: 48; y: 60
                width: root.wide ? 2464 : 1760; height: 1352
                Behavior on width { enabled: Look.motion === "full"; NumberAnimation { duration: 160; easing.type: Easing.OutQuad } }
                title: root.scene?.name[root.look] ?? "picture.scn"
                sub: Qt.locale("en").toString(her.clock.date, "dddd").toLowerCase() + ", " + her.parts[her.part]
                icon: "image"
                buttons: [["left", () => root.turn(-1)], ["arr", () => root.turn(1)], ["max", () => Busy.toggle("config", "scene")]]
                body: root.look ? root.c.paperPale : root.c.deep

                Image { anchors.fill: parent; source: Qt.resolvedUrl("art/night/points.png"); fillMode: Image.Tile; smooth: false; visible: place.status !== Image.Ready }
                Image {
                    id: place
                    visible: !!root.scene
                    source: root.scene ? `${root.folder}place/${root.scene.place[root.look]}.png` : ""
                    x: root.scene ? -2 * (root.wide ? Math.min(root.scene.at[root.look][0], implicitWidth - 1230) : root.scene.at[root.look][0]) : 0
                    y: root.scene ? -2 * Math.max(0, root.scene.at[root.look][1]) : 0
                    width: 2 * implicitWidth; height: 2 * implicitHeight
                    smooth: false
                }
                Image {      // somebody else's picture
                    anchors.fill: parent
                    source: root.scene ? "" : Look.picture("mix")
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: 2560
                    asynchronous: true
                }
                Loader { active: snowing.visible; sourceComponent: Row { Repeater { model: 2; Art { name: "flakes"; paper: true; Art { y: 680; name: "flakes"; paper: true } } } } }
                Snow { id: snowing; opacity: 0; width: 100 }

                Part { name: "Clock"; fit: true; visible: Look.shows("clock") && !root.wide; x: root.look ? 22 : 72; y: root.look ? 74 : 70; width: 1240; height: 1000 }
                Item {       // of its own, so that no measure takes her for the frame of the words
                    Image {
                        visible: !!root.scene && status === Image.Ready
                        source: root.scene ? `${root.folder}her/${root.scene.her[root.look]}.png` : ""
                        x: root.scene ? 2 * root.scene[root.wide ? "wide" : "x"][root.look] : 0
                        y: root.scene ? 2 * root.scene.y[root.look] : 0
                        width: 2 * implicitWidth; height: 2 * implicitHeight
                        smooth: false
                        MouseArea { anchors.fill: parent; enabled: !root.wide; onClicked: root.at++ }
                    }
                }
                Says {
                    readonly property var said: her.pages[root.at % her.pages.length]
                    visible: Look.shows("words") && !root.wide
                    t: root.t; c: root.c
                    x: 38; y: 1266 - height
                    width: 1684
                    who: said.who; hearts: said.hearts; line: said.line; small: said.small
                    rounds: [["menu", () => Busy.toggle("dashboard")], ["next", () => root.at++], ["skip", () => root.turn(1)]]
                }
            }
            Her { id: her }

            // ---- the things beside it
            component Thing: Item { property int place; visible: !root.wide; readonly property var at: (sheet.tall ? [[48, 1480], [980, 1480], [980, 1930], [48, 1880]] : [[1912, 48], [1920, 408], [1912, 796], [1920, 1140]])[place]; x: at[0]; y: at[1] }
            Thing { place: 0; Loader { active: Look.shows("calendar"); sourceComponent: Sheet { t: root.t; c: root.c; onClicked: Busy.toggle("dashboard") } } }
            Thing { place: 1; Loader { active: Look.shows("plan"); sourceComponent: Stars { t: root.t; c: root.c; width: 612; height: 392; onOpened: Busy.toggle("dashboard", "plan") } } }
            Thing { place: 2; Loader { active: Look.shows("music"); sourceComponent: Radio { t: root.t; c: root.c; onOpened: Busy.toggle("dashboard", "media") } } }
            Thing { place: 3; Loader { active: Look.shows("machine"); sourceComponent: Status { t: root.t; c: root.c; width: 612; height: 252; onOpened: Busy.toggle("dashboard") } } }
        }
    }
}
