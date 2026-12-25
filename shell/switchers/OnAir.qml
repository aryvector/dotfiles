import QtQuick
import Quickshell
import qs.core
import qs.services

// On air: the control room of a broadcaster. What comes next on the left monitor, what is on air on the right one, and
// every source in a row below. The mix is its mixing desk.
Item {
    id: root
    readonly property var t: Switch.t
    readonly property var now: Themes.json(Themes.now.theme)
    readonly property bool hangs: Switch.level === "pictures"       // the sources are the wallpapers of one theme
    // The wallpaper of a theme that is not on is not on air.
    readonly property string airs: hangs && t.id !== now.id ? "hangs" : "on air"
    readonly property var p: Switch.pictures[Switch.pick] ?? Switch.pictures[0]
    readonly property var hung: Switch.pictures[Switch.hanging]
    readonly property color ground: t.dark?.slab ?? t.dark?.bg ?? "#0e0e0e"        // behind a cut-out figure
    readonly property int chosen: hangs ? Switch.pick : Switch.sel
    readonly property int count: hangs ? Switch.pictures.length : Switch.entries.length
    readonly property int shown: Math.min(11, count)
    readonly property int first: Math.max(0, Math.min(chosen - 5, count - shown))
    readonly property real pitch: Math.min(266, 2144 / shown)
    readonly property int take: ({ none: 0, less: 240, full: 600 })[Themes.now.motion]
    // The lever: how far the next one is mixed into the picture that is on air.
    property real lever: 0
    onChosenChanged: lever = 0
    onHangsChanged: lever = 0
    function pull(to) { lever = Math.max(0, Math.min(1, to)) }
    function letGo() {
        if (lever < 1) return;
        Switch.apply(true);
        if (!Switch.built) lever = 0;
    }
    function put(i) { if (hangs) Switch.pick = i; else Switch.choose(i) }

    // What the source at `i` is called, shows and is.
    function about(i) {
        const p = Switch.pictures[i], entry = Switch.entries[i];
        // Neither for a moment, while the list grows shorter.
        if (hangs ? !p : !entry) return { title: "", url: "", ground: ground, live: false, coming: false, mix: false };
        if (hangs) return { title: p.name, url: p.url, ground: ground, live: i === Switch.hanging, coming: false, mix: false };
        const t = entry.t, kept = entry.saved;
        return { title: kept ? kept.name : t.name, url: Switch.still(t.id).url, ground: t.dark?.bg ?? "#0e0e0e", live: !kept && t.id === root.now.id, coming: t.status === "coming", mix: !!kept };
    }

    component Head: Column {
        property string says
        Mono { text: parent.says; height: 24; font.pixelSize: 14 }
        Dashes { width: parent.width }
        Item { width: 1; height: 12 }
    }
    component Lcd: Mono { lineHeightMode: Text.FixedHeight; lineHeight: 26; color: "#e8e6df" }
    component Act: Rectangle {
        id: act
        property string text
        property string says
        property bool lit
        signal clicked
        width: 138; height: 88
        color: lit ? "#e8e6df" : "#0e0e0e"
        border { width: 2; color: lit ? "#e8e6df" : "#555555" }
        Mono { x: 12; y: 14; text: act.text; color: act.lit ? "#0e0e0e" : "#e8e6df"; font { pixelSize: 24; bold: true } }
        Mono { x: 12; y: 50; text: act.says; color: act.lit ? "#0e0e0e" : "#8a8a8a"; font.pixelSize: 13 }
        TapHandler { onTapped: act.clicked() }
    }

    Item {
        width: parent.width; height: 72
        Rectangle { y: 71; width: parent.width; height: 1; color: "#2a2a2a" }
        Row {
            x: 60; height: 72
            spacing: 20
            Mono { anchors.verticalCenter: parent.verticalCenter; textFormat: Text.StyledText; text: Quickshell.env("USER") + "/switch<font color='#c6ff00'>_</font>"; color: "#e8e6df"; font { pixelSize: 18; bold: true } }
            Mono {
                anchors.verticalCenter: parent.verticalCenter
                text: root.hangs ? `// ${root.t.name} · its wallpapers · ${Switch.words[Switch.pictures.length - 1] ?? Switch.pictures.length - 1} in this set`
                    : Switch.level === "mix" ? `// ${root.t.name} · mixing desk` : `// control room · ${Switch.words[root.count] ?? root.count} sources, one of them on air`
            }
        }
        Mono {
            anchors { right: time.left; rightMargin: 20; verticalCenter: parent.verticalCenter }
            color: Switch.note ? "#c6ff00" : "#8a8a8a"
            text: Switch.note || (Switch.level === "mix" ? Switch.borrowed : root.hangs ? root.t.hangs ?? "" : "")
        }
        Mono { id: time; anchors { right: parent.right; rightMargin: 60; verticalCenter: parent.verticalCenter } text: Qt.formatTime(clock.date, "hh:mm"); color: "#e8e6df"; font { pixelSize: 22; bold: true } }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    Loader { active: Switch.level === "mix"; sourceComponent: OnAirMix { width: 2560; height: 1440 } }
    Loader { active: Switch.level !== "mix"; sourceComponent: room }

    Component {
        id: room
        Item {
            Monitor {
                id: next
                readonly property var about: root.about(root.chosen)
                x: 60; y: 100
                width: 1200
                title: root.hangs ? `${root.chosen + 1} ${about.title}` : Switch.entry.saved ? about.title : Switch.number(root.t) + " " + about.title
                aside: root.hangs ? root.p.file : Switch.entry.saved ? Switch.made(Switch.entry.saved) : root.t.kanji ?? ""
                says: root.hangs ? root.p.file ? "from your pictures" : "the theme stands on its own colours"
                    : about.coming ? "a drawing, it is not built yet" : about.live ? "on air already" : Switch.still(root.t.id).when ? `a still from ${Switch.still(root.t.id).when} · not running yet` : "not running yet"
                source: about.url; ground: about.ground; whole: root.hangs
            }
            Monitor {
                x: 1300; y: 100
                width: 1200
                live: true
                tag: root.airs
                title: root.hangs ? `${Switch.hanging + 1} ${root.hung.name}` : Switch.number(root.now) + " " + root.now.name
                aside: root.hangs ? root.hung.file : root.now.kanji ?? ""
                says: root.hangs ? root.t.id === root.now.id ? "on the desk now" : "when this theme is on" : Switch.still(root.now.id).when ? `your desktop, a still from ${Switch.still(root.now.id).when}` : "your desktop"
                source: root.lever ? next.source : ""; ground: next.ground; whole: root.hangs      // seen through the holes
                Rectangle {
                    id: airing
                    anchors.fill: parent
                    color: root.hangs ? root.ground : root.now.dark.bg
                    Image { anchors.fill: parent; source: root.hangs ? root.hung.url : Switch.still(root.now.id).url; sourceSize.width: 1280; fillMode: root.hangs ? Image.PreserveAspectFit : Image.PreserveAspectCrop; asynchronous: true; cache: false }
                }
                DotWipe { anchors.fill: parent; from: airing; progress: root.lever; cell: 44 * 1200 / 2560 }
            }

            // ---- the sources, and a key for each
            Repeater {
                model: root.shown
                Item {
                    id: source
                    required property int index
                    readonly property int i: index + root.first
                    readonly property var about: root.about(i)
                    readonly property bool on: i === root.chosen
                    readonly property color ink: about.live || on ? "#0e0e0e" : "#e8e6df"
                    x: 60 + root.pitch * index; y: 864
                    width: root.pitch - 16
                    Rectangle { visible: source.on || source.about.live; anchors { fill: small; margins: -4 } color: source.about.live ? "#c6ff00" : "#e8e6df" }
                    Rectangle {
                        id: small
                        width: parent.width; height: picture.height + 32
                        color: "#151515"
                        Rectangle {
                            id: picture
                            width: parent.width; height: Math.round(width * 9 / 16)
                            color: source.about.ground
                            border { width: 1; color: "#2a2a2a" }
                            Image { anchors { fill: parent; margins: 1 } source: source.about.url; sourceSize.width: 640; fillMode: root.hangs ? Image.PreserveAspectFit : Image.PreserveAspectCrop; asynchronous: true; cache: false; opacity: source.about.coming && !source.on ? 0.62 : 1 }
                        }
                        Mono { x: 10; anchors { top: picture.bottom; bottom: parent.bottom } verticalAlignment: Text.AlignVCenter; width: parent.width - 20; elide: Text.ElideRight; text: `${source.i + 1} ${source.about.title}`; color: source.about.coming ? "#8a8a8a" : "#e8e6df"; font.pixelSize: 14 }
                    }
                    Rectangle {
                        id: button
                        y: 226; width: parent.width; height: 88
                        z: 1
                        color: source.about.live ? "#c6ff00" : source.on ? "#e8e6df" : "#0e0e0e"
                        border { width: 2; color: source.about.live ? "#c6ff00" : source.on ? "#e8e6df" : "#555555" }
                        Row {
                            x: 16; height: parent.height
                            spacing: 14
                            Mono { anchors.verticalCenter: parent.verticalCenter; text: source.i + 1; color: source.about.coming && !source.on ? "#8a8a8a" : source.ink; font { pixelSize: 34; bold: true } }
                            Mono { anchors.verticalCenter: parent.verticalCenter; text: source.about.live ? root.airs : source.on ? "next" : source.about.coming ? "coming" : source.about.mix ? "mix" : ""; color: source.about.live || source.on ? "#0e0e0e" : "#8a8a8a" }
                        }
                    }
                    TapHandler { parent: small; onTapped: root.put(source.i); onDoubleTapped: { root.put(source.i); Switch.apply(false) } }
                    TapHandler { parent: button; onTapped: root.put(source.i); onDoubleTapped: { root.put(source.i); Switch.apply(false) } }
                }
            }
            Rectangle { z: -1; x: 36; y: 1066; width: 2488; height: 306; color: "#151515"; border { width: 1; color: "#2a2a2a" } }

            // ---- on the right: the lamp, or the picture before the theme drew it its own way
            Item {
                visible: !(root.hangs && root.p.before)
                x: 2210; y: 864
                Rectangle {
                    width: 290; height: 104
                    color: "#c6ff00"
                    Mono { x: 22; anchors.verticalCenter: parent.verticalCenter; text: "ON AIR"; color: "#0e0e0e"; font { pixelSize: 42; bold: true } }
                    Sign { anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter } text: "放送中"; color: "#0e0e0e"; font.pixelSize: 22 }
                }
                Mono {
                    readonly property int minutes: Math.max(0, Math.floor((clock.date - Switch.since) / 60000))
                    y: 116; width: 290
                    lineHeightMode: Text.FixedHeight; lineHeight: 24
                    text: `${Switch.number(root.now)} ${root.now.name} has been on\nsince ${Qt.formatTime(Switch.since, "hh:mm")}, ${minutes < 60 ? "" : Math.floor(minutes / 60) + " h "}${minutes % 60} min`
                }
            }
            Item {
                visible: root.hangs && !!root.p.before
                x: 2210; y: 864
                Head { width: 290; says: "// before" }
                Image { y: 38; width: 250; height: 141; sourceSize.width: 320; fillMode: Image.PreserveAspectCrop; source: root.p.before; asynchronous: true }
            }

            // ---- the panel
            Act { x: 2210; y: 1090; text: "cut"; says: "shift+enter"; onClicked: Switch.apply(true) }
            Act { x: 2362; y: 1090; text: "take"; says: "enter · " + (root.take ? root.take + " ms" : "a cut"); lit: true; onClicked: Switch.apply(false) }
            Column {
                visible: !root.hangs
                x: 60; y: 1210
                Head { width: 780; says: "// on take" }
                Row { Lcd { width: 86; text: "changes"; color: "#8a8a8a" } Mono { width: 694; wrapMode: Text.Wrap; lineHeightMode: Text.FixedHeight; lineHeight: 26; color: "#e8e6df"; text: Switch.brings(root.t) } }
                Row { Lcd { width: 86; text: "stays"; color: "#8a8a8a" } Lcd { text: "your windows, workspaces and keys" } }
            }
            Column {
                visible: !root.hangs
                x: 900; y: 1210
                Head { width: 560; says: "// rundown 番組表" }
                Lcd { text: Switch.draft.sun ? Sun.text : `${Switch.draft.look} all day` }
                Lcd { text: "a new wallpaper every 30 min: " + (Switch.draft.rotate ? "on" : "off") }
                Lcd { color: "#8a8a8a"; text: "only while the desktop is empty" }
            }
            Column {
                visible: !root.hangs
                x: 1520; y: 1210
                Head { width: 630; says: "// without opening this room" }
                Cap { height: 30; keys: ["super", "shift", "`"]; says: "take the next source" }
                Cap { height: 30; keys: ["super", "ctrl", "`"]; says: "take one at random" }
            }
            Column {
                visible: root.hangs
                x: 60; y: 1210
                Head { width: 780; says: "// the rule here" }
                Serif { width: 780; wrapMode: Text.Wrap; lineHeightMode: Text.FixedHeight; lineHeight: 26; text: root.t.prints ?? "Its pictures hang as they are." }
            }
            Column {
                visible: root.hangs
                x: 900; y: 1210
                Head { width: 560; says: "// where it hangs" }
                Mono { width: 560; wrapMode: Text.Wrap; lineHeightMode: Text.FixedHeight; lineHeight: 26; color: "#e8e6df"; text: root.t.hangs ?? "all of it, behind everything" }
            }
            Column {
                visible: root.hangs
                x: 1520; y: 1210
                Head { width: 630; says: "// more of them" }
                Cap { height: 30; keys: ["+"]; says: "add a picture: opens the folder"; onClicked: Switch.add() }
                Cap { height: 30; keys: ["s"]; says: "a new one every 30 min: " + (Switch.draft.rotate ? "on" : "off") }
            }
            Head { x: 2210; y: 1210; width: 290; says: "// by hand" }
            Rectangle {
                x: 2210; y: 1262; width: 290; height: 36
                color: "#0e0e0e"
                border { width: 2; color: "#555555" }
                Rectangle { x: -2 + root.lever * 268; y: -12; width: 26; height: 60; color: "#e8e6df" }
                MouseArea {
                    anchors { fill: parent; margins: -12 }
                    property real turned: 0
                    onPressed: mouse => root.pull((mouse.x - 25) / 264)
                    onPositionChanged: mouse => root.pull((mouse.x - 25) / 264)
                    // Not before the button is up: the room is gone then, and the hand would drag over the windows below.
                    onReleased: root.letGo()
                    onWheel: event => { root.pull(root.lever - event.angleDelta.y / 1200); root.letGo() }
                }
            }
            Mono { x: 2210; y: 1330; font.pixelSize: 14; text: "drag it, or turn the wheel on it" }
        }
    }

    // ---- the keys
    Row {
        x: 60; y: 1390
        spacing: 34
        Cap { visible: Switch.level !== "mix"; keys: ["1", "1234567890-"[Math.min(11, root.count) - 1]]; between: "to"; says: "or" }
        Cap { visible: Switch.level !== "mix"; keys: ["←", "→"]; says: root.hangs ? "put one on next" : "put a source on next" }
        Cap { visible: Switch.level === "mix"; keys: ["←", "→"]; says: "a strip" }
        Cap { visible: Switch.level === "mix"; keys: ["↑", "↓"]; says: "or the wheel: turn it" }
        Cap { visible: Switch.level === "mix" && Switch.row < 6; keys: ["1", "1234567890-"[Math.min(11, Switch.themes.length) - 1]]; between: "to"; says: "straight to a source" }
        Cap { visible: Switch.level === "mix" && Switch.part === "widgets"; keys: ["space"]; says: "press a pad"; onClicked: Switch.toggle(root.t.widgets[Switch.chip]) }
        Cap { visible: Switch.level === "mix"; keys: ["backspace"]; says: "its own again" }
        Cap { visible: Switch.level === "mix"; keys: ["s"]; says: "store"; onClicked: Switch.nameIt() }
        Cap { keys: ["enter"]; says: "take"; onClicked: Switch.apply(false) }
        Cap { visible: Switch.level !== "mix"; keys: ["space"]; says: "hold to see it full screen" }
        Cap { visible: root.hangs && !!root.p.before; keys: ["o"]; says: "hold: the picture before" }
        Cap { visible: Switch.level === "themes"; keys: ["↓"]; says: "its wallpapers"; onClicked: Switch.enter("pictures") }
        Cap { visible: Switch.level === "themes" && !Switch.entry.saved; keys: ["r"]; says: "one at random"; onClicked: Switch.other("random") }
        Cap { visible: Switch.level === "themes" && !!Switch.entry.saved; keys: ["delete"]; says: "forget this mix" }
        Cap { visible: root.hangs; keys: ["↑"]; says: "back to the sources"; onClicked: Switch.back() }
        Cap { keys: ["esc"]; says: Switch.level === "mix" ? "back to the room" : "leave the room"; onClicked: Switch.level === "mix" ? Switch.back() : Switch.close() }
    }
    Row {
        anchors { right: parent.right; rightMargin: 60 }
        y: 1390
        spacing: 34
        Cap { keys: ["tab"]; says: "another face" }
        Cap { visible: Switch.level === "themes"; keys: ["m"]; says: "mix"; onClicked: Switch.enter("mix") }
    }
}
