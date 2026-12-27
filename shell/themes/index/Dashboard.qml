import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.core
import qs.services
import "plate.js" as Plate
import "skin.js" as Skin
import "sky.js" as Sky
import "words.js" as Words

// The dashboard: the day as a paragraph that you read, and its underlined words lead to their part of the page. The song is
// the figure beside it; everything else stands in dashed rows below, each with the key that brings you there.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var s: Skin.of(t, Look.light)
    readonly property real unit: Math.min(screen.height / 1440, screen.width / 2000)      // the bar has the same
    readonly property var player: Media.player
    readonly property var desk: board      // inside a component `board: board` would mean itself
    property bool full: false              // the halftones come a frame after the rest, so that it opens at once
    property real openedAt: Date.now()
    Timer { running: true; interval: 16; onTriggered: root.full = true }
    function leave() { if (Busy.sheet === "dashboard") Busy.sheet = "" }      // not the one that comes after it

    screen: bar.screen
    color: s.bg
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins { top: 42 * unit; bottom: 45 * unit }
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-dashboard"
    HyprlandFocusGrab { active: true; windows: [root, root.bar]; onCleared: root.leave() }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "dashboard" } }

    FileView { id: up; path: "/proc/uptime"; blockLoading: true; printErrors: false }
    Connections { target: board; function onNowChanged() { up.reload() } }
    readonly property string span: {
        const minutes = Math.floor(parseFloat(up.text()) / 60) || 0, hours = Math.floor(minutes / 60);
        return hours > 47 ? Math.floor(hours / 24) + " days" : hours ? hours + " h" : minutes + " min";
    }

    // ---- the day in words. What changes from second to second is not in it, so that no line jumps.
    readonly property var sky: Weather.now
    readonly property bool night: !!sky && (board.now < new Date(sky.daily.sunrise[0]) || board.now > new Date(sky.daily.sunset[0]))
    // What the focus is for, else what comes next.
    readonly property var main: Pomodoro.task ?? (Pomodoro.begun ? null : Todo.next ?? Todo.tasks[0] ?? null)
    readonly property bool strained: (board.programs[0]?.cpu ?? 0) > 80
    readonly property string day: {
        const cap = text => text.charAt(0).toUpperCase() + text.slice(1), link = (part, words) => `<a href="${part}">${Words.escape(words)}</a>`;
        const said = [], left = Todo.tasks.length, next = Todo.next ?? Todo.tasks[0], news = Updates.state === "known" ? Updates.list.length : 0;
        if (sky) {
            const [rise, set, again] = [sky.daily.sunrise[0], sky.daily.sunset[0], sky.daily.sunrise[1]].map(at => new Date(at));
            said.push(cap(Weather.name(sky.current.weather_code)) + (Weather.rain.length ? ", " + (Weather.rainWords || "no rain in sight") : "") + ".");
            said.push(night ? `The sun comes up at ${Settings.time(board.now < rise ? rise : again)}.` : `The sun goes down at ${Settings.time(set)}.`);
        }
        if (!left) said.push(`Nothing is left ${link("t", "to do")}.`);
        else {
            const when = board.when(next), what = Notifs.clean(next.what, 60);
            said.push(`${link("t", cap(Words.number(left)) + (left === 1 ? " thing" : " things"))} ${left === 1 ? "is" : "are"} left to do, ${left === 1 ? "" : "first "}${link("next", what)}${when ? ", " + when : ""}.`);
        }
        if (Pomodoro.running) said.push(`The ${link("f", "clock")} is running${Pomodoro.task ? " for it" : ""}.`);
        if (news) said.push(`${link("u", cap(Words.number(news)) + (news === 1 ? " update" : " updates"))} ${news === 1 ? "waits" : "wait"}${Updates.restart ? ", with a restart" : ""}.`);
        if (strained) said.push(`${link("p", cap(board.programs[0].name))} works hard.`);
        return said.join(" ");
    }
    function follow(link) {
        if (link === "next") board.edit(Todo.next ?? Todo.tasks[0]);
        else if (link === "u") Busy.toggle("config", "updates");
        else board.goTo(link);
    }

    // ---- pieces
    component M: Mono { s: root.s }
    component Dim: Mono { s: root.s; color: root.s.muted }
    component S: Serif { s: root.s; maximumLineCount: 1 }
    // A key, and what it opens. Filled while its part has the keys.
    component Cap: Key {
        id: cap
        property string part
        property var act: () => part === "t" ? board.write() : part === "n" ? board.note() : board.goTo(part)
        readonly property bool lit: !!part && board.part === part
        s: root.s
        text: part
        color: lit ? root.s.slab : "transparent"
        ink: lit ? root.s.onSlab : at.containsMouse ? root.s.accText : root.s.fg
        edge: lit || at.containsMouse ? root.s.acc : root.s.muted
        MouseArea { id: at; anchors { fill: parent; margins: -7 } hoverEnabled: true; onClicked: cap.act() }
    }
    // The head of a part: its key, "// name", a word at the right and a dashed line.
    component Head: Item {
        property alias part: cap.part
        property alias title: title.text
        property alias note: note.text
        property alias room: note.anchors.rightMargin
        property bool lit: false             // the word in the accent
        signal pressed
        property bool link: false
        width: parent?.width ?? 0
        height: 34
        Cap { id: cap; visible: part }
        Dim { id: title; x: cap.visible ? cap.width + 12 : 0; height: 24; verticalAlignment: Text.AlignVCenter; font.letterSpacing: 1.2 }
        Dim {
            id: note
            anchors.right: parent.right
            width: Math.min(implicitWidth, parent.width - title.x - title.implicitWidth - 20 - anchors.rightMargin)
            height: 24
            verticalAlignment: Text.AlignVCenter
            color: parent.lit || over.containsMouse ? root.s.accText : root.s.muted
            MouseArea { id: over; anchors { fill: parent; margins: -6 } enabled: note.parent.link; hoverEnabled: enabled; onClicked: note.parent.pressed() }
        }
        Dash { anchors.bottom: parent.bottom; width: parent.width; ink: root.s.muted }
    }
    component Entry: BoardField {
        id: entry
        board: root.desk
        verticalAlignment: TextInput.AlignVCenter
        color: root.s.fg; selectionColor: root.s.acc; selectedTextColor: root.s.onSlab
        font { family: root.s.serif; pixelSize: 22 }
        cursorDelegate: Item { visible: entry.activeFocus; width: 12; Rectangle { x: 1; anchors { bottom: parent.bottom; bottomMargin: 2 } width: 11; height: 3; color: root.s.accText } }
    }
    component Cross: M {                     // takes a line away
        id: cross
        signal pressed
        width: 34; height: parent.height
        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
        color: at2.containsMouse ? root.s.accText : root.s.muted
        font.pixelSize: 20
        text: "×"
        MouseArea { id: at2; anchors.fill: parent; hoverEnabled: true; onClicked: cross.pressed() }
    }
    component Mine: Rectangle { anchors.fill: parent; color: Qt.alpha(root.s.acc, 0.1); Rectangle { width: 3; height: parent.height; color: root.s.acc } }       // the line that has the keys

    FocusScope {
        id: page
        x: (root.width - width * scale) / 2
        y: (root.screen.height - height * scale) / 2 - root.margins.top
        width: 2560; height: 1440
        scale: Math.min(root.unit, root.width / 2560)
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => board.key(event)
        Board { id: board; onLeave: root.leave() }
        MouseArea { x: -2000; width: 6560; height: 1440; onClicked: board.stop() }      // a click elsewhere ends the typing

        // ==================== the day
        Dim { x: 88; y: 76; font.letterSpacing: 1.2; text: `// today · week ${board.week} · ${board.iso(board.now)}` }
        Row {
            anchors { right: parent.right; rightMargin: 1000 }
            y: 72
            spacing: 10
            Cap { text: "?"; act: () => board.help = true }
            Dim { height: 24; verticalAlignment: Text.AlignVCenter; text: "all keys" }
            Item { width: 8; height: 1 }
            Cap { text: "esc"; act: () => root.leave() }
            Dim { height: 24; verticalAlignment: Text.AlignVCenter; text: "closes" }
        }
        S { x: 78; y: 296 - baselineOffset; font { pixelSize: 250; letterSpacing: -6; features: { "lnum": 1 } } renderType: Text.CurveRendering; text: board.now.getDate() }
        S { x: 90; y: 366 - baselineOffset; font.pixelSize: 52; text: Qt.locale("en_US").toString(board.now, "dddd").toLowerCase() }
        S { x: 90; y: 420 - baselineOffset; color: root.s.muted; font.pixelSize: 52; text: Qt.locale("en_US").toString(board.now, "MMMM").toLowerCase() }
        Text {
            id: words
            x: 400; y: 118
            width: 744; height: 424
            color: root.s.fg
            linkColor: root.s.accText
            textFormat: Text.StyledText
            wrapMode: Text.Wrap
            elide: Text.ElideRight
            lineHeight: 1.08
            font { family: root.s.serif; pixelSize: text.length > 420 ? 34 : text.length > 330 ? 38 : 43 }
            text: root.day
            onLinkActivated: link => root.follow(link)
            HoverHandler { cursorShape: words.hoveredLink ? Qt.PointingHandCursor : Qt.ArrowCursor }
        }

        // ---- the weather, drawn
        Item {
            x: 1200; y: 118; z: town.open ? 1 : 0
            width: 360
            Sky { s: root.s; grid: 9; rows: root.sky ? Sky.PICTURES[Sky.kind(root.sky.current.weather_code, root.night)] : Sky.GRID.concat(Sky.GRID).map(row => row + row) }
            S { visible: !!root.sky; x: 270; width: 90; horizontalAlignment: Text.AlignRight; y: 62 - baselineOffset; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 30; font { pixelSize: 72; letterSpacing: -2; features: { "lnum": 1 } } text: root.sky ? Math.round(root.sky.current.temperature_2m) + "°" : "" }
            TextMetrics { id: name; font { family: root.s.mono; pixelSize: 16 } text: Weather.town || "set a town" }
            Town { id: town; y: 210; width: open ? 360 : Math.min(Math.ceil(name.advanceWidth) + 2, 170); t: root.t; size: 16; ink: Weather.place ? root.s.fg : root.s.accText }
            Dim {
                visible: !town.open
                x: town.width + 8; y: 210
                width: 360 - x; height: town.height
                verticalAlignment: Text.AlignVCenter
                text: root.sky ? `· wind ${Math.round(root.sky.current.wind_speed_10m)} km/h` : Weather.place ? "· no answer yet" : ""
            }
            // Twelve hours of rain, two columns of dots for each.
            Item {
                visible: Weather.rain.length > 0
                y: 246
                width: 360; height: 104
                Loader {
                    active: root.full
                    sourceComponent: Halftone { ink: root.s.fg; columns: 24; rows: 5; grid: 15; levels: [].concat(...Weather.rain.map(hour => { const v = hour.rain < 0.1 ? 0 : Math.min(1, 0.2 + Math.sqrt(hour.rain / 5)); return [v, v] })) }
                }
                Repeater {
                    model: 4
                    Dim { required property int index; x: index * 90; y: 80; font.pixelSize: 15; text: Weather.rain[3 * index]?.at ?? "" }
                }
                Dim { anchors.right: parent.right; y: 80; font.pixelSize: 15; text: "rain" }
            }
            Repeater {
                model: Math.min(3, Weather.days.length)
                Row {
                    id: then
                    required property int index
                    readonly property var one: Weather.days[index] ?? Weather.days[0]
                    x: index * 124; y: 372
                    spacing: 8
                    Sky { s: root.s; grid: 3; rows: Sky.small(Sky.PICTURES[Sky.kind(then.one.code, false)]) }
                    Column {
                        Dim { font.pixelSize: 14; text: then.one.at }
                        S { font.pixelSize: 24; text: then.one.warm }
                    }
                }
            }
        }

        // ==================== the figure: what plays
        Frame {
            id: song
            x: 1628; y: 76
            width: 844; height: 474
            s: root.s
            crumbs: ["fig. 01", !root.player ? "silence" : Media.playing ? "now playing" : "paused"]
            note: root.player ? Media.time : ""

            // Without a song the picture of the desktop, or the mark of the site when there is none.
            Item {
                visible: !root.player
                anchors.fill: parent
                clip: true
                Image {
                    id: plate
                    visible: status === Image.Ready
                    width: parent.width; height: width * 1130 / 1486
                    y: -100
                    source: root.player ? "" : Look.picture("index")
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: 1720
                    layer { enabled: plate.visible; effect: MultiEffect { saturation: -1 } }
                }
                Image { visible: !root.player && plate.status !== Image.Ready; source: visible ? Plate.mark(840, 432, 14, root.s.fg, root.s.acc, [{ x: 420, w: 70 }], { x: 560, y: 300, w: 180, h: 48 }) : "" }
                TitleBox { x: 28; y: 28; s: root.s; size: 54; text: "無音" }
                Rectangle {
                    x: 28; y: parent.height - height - 24
                    width: Math.max(hush.implicitWidth, hint.implicitWidth) + 40; height: 84
                    color: root.s.tile
                    border { width: 1; color: root.s.paper }
                    S { id: hush; x: 20; y: 11; color: root.s.paper; font.pixelSize: 27; text: "nothing is playing." }
                    M { id: hint; x: 20; y: 49; color: "#a9a79f"; text: "play a song to see it here" }
                }
            }

            Item {
                visible: !!root.player
                anchors.fill: parent
                Rectangle {
                    x: 26; y: 26
                    width: 246; height: 246
                    color: root.s.tile
                    border { width: 1; color: root.s.muted }
                    Image { visible: sleeve.status !== Image.Ready && !!root.player; anchors.centerIn: parent; source: visible ? Plate.mark(244, 244, 10, root.s.paper, root.s.lamp, [{ x: 98, w: 46 }], { x: 140, y: 176, w: 76, h: 22 }) : "" }
                    TitleBox { visible: sleeve.status !== Image.Ready; x: 18; y: 18; s: root.s; size: 34; text: "音楽" }
                    Image { id: sleeve; visible: status === Image.Ready; anchors { fill: parent; margins: 1 } source: Media.cover; sourceSize: Qt.size(490, 490); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                }
                Column {
                    x: 300; y: 20
                    width: 514
                    Serif {
                        width: parent.width
                        s: root.s
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        lineHeight: 0.95
                        font.pixelSize: text.length > 44 ? 32 : 42
                        text: Notifs.clean(Media.title, 90)
                    }
                    Item { width: 1; height: 8 }
                    S { width: parent.width; font.pixelSize: 23; text: Notifs.clean(root.player?.trackArtist ?? "", 90) || "unknown artist" }
                    Dim { visible: text; width: parent.width; height: 28; verticalAlignment: Text.AlignVCenter; text: Notifs.clean(root.player?.trackAlbum ?? "", 90) }
                }
                // who can play
                Row {
                    visible: Mpris.players.values.length > 1
                    x: 300; y: 194
                    spacing: 10
                    Repeater {
                        model: Mpris.players.values.slice(0, 4)
                        Pill { required property var modelData; s: root.s; on: modelData === root.player; text: Notifs.clean(modelData.identity, 12).toLowerCase(); onClicked: Media.chosen = modelData.dbusName }
                    }
                }
                Row {
                    x: 300; y: 240
                    spacing: 10
                    Pill { s: root.s; visible: Media.canPrevious; text: "back"; onClicked: Media.previous() }
                    Pill { s: root.s; on: true; text: Media.playing ? "pause" : "play"; onClicked: Media.toggle() }
                    Pill { s: root.s; visible: Media.canNext; text: "next"; onClicked: Media.next() }
                    Item { width: 4; height: 1 }
                    Key { s: root.s; anchors.verticalCenter: parent.verticalCenter; text: "space" }
                }
                // what came out of the speaker in the last five seconds
                Loader {
                    x: 36; y: 300
                    active: root.full && !!root.player
                    visible: !Lyrics.line        // the words take its place
                    sourceComponent: Tone { s: root.s; ground: root.s.card; grid: 12; rows: 7; levels: Media.playing ? Media.wave.map(v => Math.sqrt(v)) : Array(64).fill(0) }
                }
                Verse { visible: !!Lyrics.line; x: 26; y: 292; width: 788; s: root.s; large: 36; small: 29; after: 18 }
                Rectangle {
                    visible: root.player?.lengthSupported ?? false
                    x: 26; y: 402
                    width: 788; height: 8
                    color: root.s.ghost
                    Rectangle { height: 8; width: root.player?.length > 0 ? parent.width * Math.max(0, Math.min(1, root.player.position / root.player.length)) : 0; color: root.s.acc }
                    MouseArea {
                        anchors { fill: parent; topMargin: -12; bottomMargin: -12 }
                        enabled: root.player?.canSeek ?? false
                        preventStealing: true
                        function go(x) { root.player.position = root.player.length * Math.max(0, Math.min(1, x / width)) }
                        onPressed: event => go(event.x)
                        onPositionChanged: event => go(event.x)
                    }
                }
            }
        }

        // ==================== to do
        Item {
            x: 88; y: 590
            width: 712
            Head { part: "t"; title: "// to do"; lit: Todo.tasks.length > 0; note: (Todo.tasks.length ? Todo.tasks.length + " left" : "nothing left") + (list.below > 0 ? ` · ${list.below} more ↓` : "") }
            Item {
                id: fresh
                readonly property bool on: board.typing === "new"
                y: 34
                width: parent.width; height: 46
                M { width: 24; height: 45; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; color: root.s.accText; font.pixelSize: 22; text: "+" }
                S { visible: !fresh.on || !board.draft; x: 52; height: 45; verticalAlignment: Text.AlignVCenter; color: root.s.muted; font.pixelSize: 22; text: "fri 9:30 dentist" }
                MouseArea { anchors.fill: parent; enabled: !fresh.on; cursorShape: Qt.IBeamCursor; onClicked: board.write() }
                Entry { x: 52; width: soon.x - x - 14; height: 45; what: "new" }
                M { id: soon; anchors { right: parent.right; rightMargin: 8 } height: 45; verticalAlignment: Text.AlignVCenter; color: root.s.accText; text: fresh.on && board.draft ? board.meaning || "enter adds it" : "" }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: fresh.on ? root.s.acc : root.s.muted }
            }
            ListView {
                id: list
                readonly property int below: board.tasks.length - Math.round((contentY + height) / 44)
                readonly property int at: board.part === "t" ? board.at : -1
                y: 80
                width: parent.width; height: 308
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: board.tasks.length       // a number: the list stays where it is when one changes
                onAtChanged: if (at >= 0) positionViewAtIndex(at, ListView.Contain)
                delegate: Item {
                    id: job
                    required property int index
                    readonly property var task: board.tasks[index] ?? null
                    readonly property bool done: task?.done ?? false
                    readonly property bool edits: board.typing === "edit" && board.edited === task
                    readonly property bool late: !!task && Todo.late(task)
                    width: list.width; height: 44
                    Rectangle { anchors.fill: parent; visible: over.hovered; color: root.s.ghost }
                    HoverHandler { id: over }
                    Mine { visible: !!job.task && board.task === job.task && !fresh.on }
                    M { x: 8; height: 43; verticalAlignment: Text.AlignVCenter; color: job.done || box.containsMouse ? root.s.accText : root.s.muted; text: job.done ? "[x]" : "[ ]" }
                    MouseArea { id: box; width: 48; height: 44; hoverEnabled: true; onClicked: job.done ? Todo.untick(job.task) : Todo.tick(job.task) }
                    S {
                        visible: !job.edits
                        x: 52
                        width: due.x - x - 14; height: 43
                        verticalAlignment: Text.AlignVCenter
                        color: job.done ? root.s.muted : root.s.fg
                        font { pixelSize: 22; strikeout: job.done }
                        text: job.task?.what ?? ""
                        MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: board.edit(job.task) }
                    }
                    Loader { active: job.edits; x: 52; width: due.x - x - 14; height: 43; sourceComponent: Entry { what: "edit" } }
                    M {
                        id: due
                        anchors { right: parent.right; rightMargin: 40 }
                        height: 43
                        verticalAlignment: Text.AlignVCenter
                        color: job.edits || job.late || job.task === Todo.next ? root.s.accText : root.s.muted
                        text: job.edits ? board.meaning || "enter keeps it" : job.done ? "done" : (job.late ? "late · " : "") + board.when(job.task)
                    }
                    Cross { anchors.right: parent.right; opacity: over.hovered ? 1 : 0; onPressed: Todo.remove(job.task) }
                    Dash { anchors.bottom: parent.bottom; width: parent.width; ink: root.s.light ? root.s.muted : root.s.line }
                }
            }
            S { visible: !board.tasks.length; y: 80; height: 44; x: 52; verticalAlignment: Text.AlignVCenter; color: root.s.muted; font.pixelSize: 22; text: "nothing to do." }
        }

        // ==================== the days
        Item {
            id: days
            x: 860; y: 590
            width: 700
            function turn(by) { const to = new Date(board.day.getFullYear(), board.day.getMonth() + by, 1); board.pick(to.getFullYear() === board.now.getFullYear() && to.getMonth() === board.now.getMonth() ? new Date() : to) }
            Head { part: "d"; title: "// " + Settings.date(board.day, "MMMM yyyy").toLowerCase() }
            Row {
                anchors.right: parent.right
                Repeater {
                    model: ["←", "→"]
                    M {
                        id: arrow
                        required property string modelData
                        required property int index
                        width: 34; height: 28
                        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                        color: turns.containsMouse ? root.s.accText : root.s.fg
                        font.pixelSize: 20
                        text: modelData
                        MouseArea { id: turns; anchors.fill: parent; hoverEnabled: true; onClicked: days.turn(arrow.index ? 1 : -1) }
                    }
                }
            }
            Repeater { model: Settings.weekdays; Dim { required property string modelData; required property int index; x: index * 100; y: 42; width: 100; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 15; text: modelData } }
            Repeater {
                model: 42
                Item {
                    id: cell
                    required property int index
                    readonly property var one: board.month[index]
                    x: index % 7 * 100; y: 66 + Math.floor(index / 7) * 45
                    width: 100; height: 45
                    Rectangle {
                        anchors { fill: parent; margins: 2 }
                        color: cell.one.marked ? root.s.slab : cell.one.picked || near.containsMouse ? root.s.ghost : "transparent"
                        border { width: cell.one.picked ? 2 : cell.one.today ? 1 : 0; color: root.s.acc }
                    }
                    S {
                        anchors { centerIn: parent; verticalCenterOffset: -3 }
                        color: cell.one.marked ? root.s.onSlab : cell.one.today ? root.s.accText : cell.one.inside ? root.s.fg : root.s.muted
                        opacity: cell.one.inside || cell.one.marked ? 1 : 0.55
                        font { pixelSize: 23; features: { "lnum": 1 } }
                        text: cell.one.date.getDate()
                    }
                    Row {
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 5 }
                        spacing: 4
                        Repeater { model: Math.min(4, cell.one.tasks); Rectangle { width: 5; height: 5; radius: 2.5; color: cell.one.marked ? root.s.onSlab : root.s.acc } }
                    }
                    MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; onClicked: board.pick(cell.one.date); onDoubleClicked: board.open(cell.one.date); onWheel: event => board.move(event.angleDelta.y > 0 ? -7 : 7) }
                }
            }
            Item {
                id: plan
                readonly property bool on: board.typing === "day"
                readonly property var there: board.on(board.day).filter(task => !task.done)
                y: 342
                width: parent.width; height: 46
                M { id: dated; height: 45; verticalAlignment: Text.AlignVCenter; color: plan.on || board.part === "d" ? root.s.accText : root.s.muted; text: plan.on ? board.meaning : Settings.date(board.day, "ddd d MMM").toLowerCase() }
                Entry { x: dated.width + 16; width: parent.width - x; height: 45; what: "day" }
                S {
                    visible: !plan.on
                    x: dated.width + 16
                    width: parent.width - x; height: 45
                    verticalAlignment: Text.AlignVCenter
                    color: plan.there.length ? root.s.fg : root.s.muted
                    font.pixelSize: 21
                    text: plan.there.map(task => (task.time ? Settings.time(task.when) + " " : "") + task.what).join(", ") || (board.part === "d" ? "free. enter writes on it." : "nothing planned. click a day, twice to write on it.")
                }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: plan.on ? root.s.acc : root.s.muted }
            }
        }

        // ==================== the machine, and who works in it
        Item {
            x: 1628; y: 590
            width: 844
            Head { title: "// machine"; note: "up " + root.span }
            Repeater {
                id: machine
                readonly property var rows: [
                    { name: "cpu", big: isNaN(Stats.cpu) ? "–" : Math.round(Stats.cpu) + "%", note: isNaN(Stats.cpuHeat) ? "" : Math.round(Stats.cpuHeat) + "°", past: Stats.past.cpu },
                    { name: "gpu", big: isNaN(Stats.gpu) ? "–" : Math.round(Stats.gpu) + "%", note: isNaN(Stats.gpuHeat) ? "" : Math.round(Stats.gpuHeat) + "°", past: Stats.past.gpu },
                    { name: "memory", big: Stats.memory.toFixed(1), note: Math.round(Stats.memoryAll) + " gb", past: Stats.past.memory }]
                model: 3      // a number: a meter stays while its words change
                Item {
                    id: meter
                    required property int index
                    readonly property var one: machine.rows[index]
                    x: 290 * index; y: 40
                    width: 264
                    S { id: big; height: 48; verticalAlignment: Text.AlignVCenter; font.pixelSize: 42; text: meter.one.big }
                    Dim { anchors.right: parent.right; y: 18; width: Math.min(implicitWidth, 264 - big.implicitWidth - 12); text: [meter.one.name, meter.one.note].filter(part => part).join(" · ") }
                    Loader { y: 52; active: root.full; sourceComponent: Tone { s: root.s; grid: 6; rows: 10; levels: meter.one.past.slice(-44).map(v => v / 100) } }
                }
            }
            Head { y: 164; part: "p"; title: "// busiest programs"; note: board.programs.length ? "× asks first" : "counting" }
            Repeater {
                model: board.programs.length
                Item {
                    id: work
                    required property int index
                    readonly property var one: board.programs[index] ?? null
                    visible: !!one
                    y: 198 + index * 38
                    width: 844; height: 38
                    Rectangle { anchors.fill: parent; visible: on.hovered; color: root.s.ghost }
                    HoverHandler { id: on }
                    Mine { visible: board.part === "p" && board.at === work.index }
                    MouseArea { anchors.fill: parent; onClicked: { board.goTo("p"); board.at = work.index } onDoubleClicked: board.run() }
                    Tile { x: 10; y: 5; width: 28; height: 28; s: root.s; bare: true; app: work.one ?? ({ name: " ", emblem: "", icon: "" }) }
                    S { x: 52; width: 270; height: 37; verticalAlignment: Text.AlignVCenter; font.pixelSize: 21; text: work.one?.name ?? "" }
                    Rectangle {
                        x: 340; y: 15
                        width: 250; height: 8
                        color: root.s.ghost
                        Rectangle { height: 8; width: parent.width * Math.min(1, (work.one?.cpu ?? 0) / 100); color: work.one?.cpu > 80 ? root.s.acc : root.s.fg }
                    }
                    M { x: 600; width: 70; height: 37; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter; color: work.one?.cpu > 80 ? root.s.accText : root.s.fg; text: Math.round(work.one?.cpu ?? 0) + "%" }
                    Dim { x: 690; width: 100; height: 37; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter; text: (work.one?.memory ?? 0).toFixed(1) + " gb" }
                    Cross { anchors.right: parent.right; onPressed: { board.goTo("p"); board.at = work.index; Busiest.ask(work.one) } }
                    Dash { anchors.bottom: parent.bottom; width: parent.width; ink: root.s.light ? root.s.muted : root.s.line }
                }
            }
        }

        // ==================== focus, note, screenshots, loudness, disks
        Item {
            x: 88; y: 1006
            width: 330
            Head { part: "f"; title: "// focus"; lit: Pomodoro.running; note: Pomodoro.task || !Pomodoro.begun ? "" : Pomodoro.name }
            S { x: -3; y: 38; color: Pomodoro.running ? root.s.accText : root.s.fg; font { pixelSize: 78; letterSpacing: -2; features: { "lnum": 1, "tnum": 1 } } text: Pomodoro.time }
            S { y: 138; width: parent.width; color: root.main ? root.s.fg : root.s.muted; font.pixelSize: 21; text: root.main ? "for " + root.main.what : Pomodoro.begun ? Pomodoro.about : "for nothing yet." }
            Row {
                y: 184
                spacing: 10
                Pill { s: root.s; on: true; text: Pomodoro.running ? "pause" : Pomodoro.begun ? "go on" : "start"; onClicked: !Pomodoro.begun && root.main ? Pomodoro.on(root.main) : Pomodoro.toggle() }
                Pill { visible: Pomodoro.begun; s: root.s; text: Pomodoro.task ? "finish" : "reset"; onClicked: Pomodoro.task ? Pomodoro.finish() : Pomodoro.reset() }
            }
        }
        Item {
            x: 458; y: 1006
            width: 342
            Head { part: "n"; title: "// note"; lit: board.typing === "note"; note: Memo.trouble || (board.typing === "note" ? "kept" : "") }
            Rectangle { y: 42; width: parent.width; height: 208; color: root.s.card; border { width: 1; color: board.typing === "note" ? root.s.acc : root.s.light ? root.s.muted : root.s.line } }
            S { visible: !Memo.text && board.typing !== "note"; x: 16; y: 52; color: root.s.muted; text: "nothing written yet." }
            Flickable {
                id: leaf
                x: 16; y: 52; width: 312; height: 188
                clip: true
                contentHeight: Math.max(height, note.implicitHeight)
                boundsBehavior: Flickable.StopAtBounds
                BoardText {
                    id: note
                    board: root.desk
                    width: leaf.width; height: leaf.contentHeight
                    color: root.s.fg; selectionColor: root.s.acc; selectedTextColor: root.s.onSlab
                    font { family: root.s.serif; pixelSize: 21 }
                    onCursorRectangleChanged: if (writes) leaf.contentY = Math.max(0, Math.min(cursorRectangle.y, Math.max(leaf.contentY, cursorRectangle.y + cursorRectangle.height - leaf.height)))
                    cursorDelegate: Rectangle { visible: note.writes; width: 2; color: root.s.accText }
                }
            }
        }
        Item {
            x: 860; y: 1006
            width: 700
            Head { part: "s"; title: "// screenshots"; lit: !!Shots.said; note: Shots.said || (board.shot ? "enter copies, e draws, o opens" : board.shots.length ? board.shots.length + " newest" : "none yet") }
            Repeater {
                model: Math.min(3, board.shots.length)
                Item {
                    id: photo
                    required property int index
                    readonly property int first: board.part === "s" ? Math.max(0, Math.min(board.shots.length - 3, board.at - 1)) : 0
                    readonly property var one: board.shots[first + index] ?? null
                    readonly property bool mine: !!one && board.shot === one
                    x: index * 240; y: 42
                    width: 220; height: 180
                    Rectangle { width: 220; height: 176; color: root.s.card }
                    Image { width: 220; height: 176; source: photo.one?.url ?? ""; sourceSize.width: 440; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
                    Rectangle { width: 220; height: 176; color: "transparent"; border { width: photo.mine ? 4 : 1; color: photo.mine ? root.s.acc : root.s.muted } }
                    M { y: 184; width: 220; color: photo.mine ? root.s.accText : root.s.muted; font.pixelSize: 15; text: `fig. ${String(photo.first + photo.index + 2).padStart(2, "0")} · ${photo.one?.when ?? ""}` }
                    MouseArea { anchors.fill: parent; onClicked: { board.goTo("s"); board.at = photo.first + photo.index } onDoubleClicked: board.run() }
                }
            }
        }
        Item {
            x: 1628; y: 1006
            width: 470
            Head { part: "v"; title: "// loudness"; link: Audio.speakers.length > 1; note: Audio.name(Audio.speaker).toLowerCase() + (link ? " →" : ""); onPressed: board.output() }
            Repeater {
                model: Math.min(6, board.voices.length)
                Item {
                    id: voice
                    required property int index
                    readonly property int nth: (board.part === "v" ? 6 * Math.floor(board.at / 6) : 0) + index
                    readonly property var one: board.voices[nth] ?? null
                    readonly property bool dim: one?.muted ?? false
                    visible: !!one
                    y: 38 + index * 36
                    width: 470; height: 36
                    Mine { visible: board.part === "v" && board.at === voice.nth }
                    M { x: 10; width: 130; height: 36; verticalAlignment: Text.AlignVCenter; text: voice.one?.name ?? "" }
                    Rectangle {
                        x: 150; y: 14
                        width: 240; height: 8
                        color: root.s.ghost
                        Rectangle { height: 8; width: parent.width * Math.min(1, voice.one?.volume ?? 0); color: voice.dim ? root.s.muted : root.s.acc }
                        MouseArea {
                            anchors { fill: parent; topMargin: -14; bottomMargin: -14 }
                            preventStealing: true
                            function go(x) { board.goTo("v"); board.at = voice.nth; board.loud(voice.one, x / width) }
                            onPressed: event => go(event.x)
                            onPositionChanged: event => go(event.x)
                            onWheel: event => board.loud(voice.one, voice.one.volume + (event.angleDelta.y > 0 ? 0.05 : -0.05))
                        }
                    }
                    M { anchors { right: parent.right; rightMargin: 6 } height: 36; verticalAlignment: Text.AlignVCenter; color: voice.dim ? root.s.muted : root.s.fg; text: voice.dim ? "off" : Math.round(100 * (voice.one?.volume ?? 0)) + "%"; MouseArea { anchors { fill: parent; margins: -4 } onClicked: board.mute(voice.one) } }
                }
            }
        }
        Item {
            x: 2142; y: 1006
            width: 330
            Head { title: "// disks"; lit: Net.online; note: Net.online ? "net ↓ " + Net.rate + " mb/s" : "offline" }
            Repeater {
                model: Math.min(4, Stats.disks.length)
                Item {
                    id: disk
                    required property int index
                    readonly property var one: Stats.disks[index] ?? Stats.disks[0]
                    readonly property real part: one.used / one.all
                    y: 38 + index * 40
                    width: 330; height: 40
                    M { width: 160; text: disk.one.path === "/" ? "system" : disk.one.name; font.underline: opens.containsMouse }
                    Dim { anchors.right: parent.right; text: Math.round(disk.one.all - disk.one.used) + " gb free" }
                    Rectangle { y: 24; width: 330; height: 6; color: root.s.ghost; Rectangle { height: 6; width: parent.width * disk.part; color: disk.part > 0.9 ? root.s.acc : root.s.fg } }
                    MouseArea { id: opens; anchors.fill: parent; hoverEnabled: true; onClicked: { root.leave(); Quickshell.execDetached(["xdg-open", disk.one.path]) } }
                }
            }
            Item {
                y: 48 + 40 * Math.min(4, Stats.disks.length)
                width: 330; height: 38
                Cap { y: 7; part: "u" }
                M {
                    x: 36
                    width: 200; height: 38
                    verticalAlignment: Text.AlignVCenter
                    color: Updates.list.length ? root.s.fg : root.s.muted
                    text: Updates.busy ? "looking" : Updates.state === "failed" ? "no answer" : Updates.state !== "known" ? "not known" : !Updates.list.length ? "up to date" : Updates.list.length + (Updates.list.length === 1 ? " update" : " updates")
                    MouseArea { anchors.fill: parent; enabled: Updates.list.length > 0; onClicked: Busy.toggle("config", "updates") }
                }
                Pill { visible: Updates.list.length > 0; anchors.right: parent.right; y: 3; s: root.s; on: board.part === "u"; text: "install"; onClicked: { board.goTo("u"); Updates.install() } }
            }
        }

        // ==================== the eight switches, as lines you tick
        Rectangle { y: 1290; x: -page.x / page.scale; width: root.width / page.scale; height: 2; color: root.s.fg }
        Repeater {
            model: 8
            Item {
                id: sw
                required property int index
                readonly property var one: board.switches[index]
                x: 88 + index * 298; y: 1292
                width: 298; height: 100
                opacity: one.here ? 1 : 0.45
                Rectangle { visible: hit.containsMouse; anchors.fill: parent; color: root.s.ghost }
                Rectangle { visible: sw.index > 0; width: 1; height: parent.height; color: root.s.light ? root.s.muted : root.s.line }
                MouseArea { id: hit; anchors.fill: parent; enabled: sw.one.here; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? sw.one.more() : sw.one.press() }
                Key { x: sw.index ? 18 : 0; y: 22; s: root.s; text: String(sw.index + 1) }
                S { x: sw.index ? 56 : 38; y: 16; width: 180; font.pixelSize: 25; text: sw.one.label }
                Dim { x: sw.index ? 56 : 38; y: 54; width: 220; color: sw.one.on ? root.s.accText : root.s.muted; text: sw.one.detail }
                M { anchors { right: parent.right; rightMargin: 18 } y: 24; color: sw.one.on ? root.s.accText : root.s.muted; text: sw.one.on ? "[x]" : "[ ]" }
            }
        }

        // ==================== the question, and the keys
        Rectangle { visible: board.help || !!board.question; x: -2000; width: 6560; height: 1440; color: Qt.alpha(root.s.bg, 0.78); MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: board.question ? board.answer(false) : board.help = false } }
        Frame {
            readonly property var q: board.question
            visible: !!q
            x: 880; y: 540
            width: 800; height: 290
            s: root.s
            crumbs: ["question"]
            note: "esc is no"
            MouseArea { anchors.fill: parent }
            S { x: 40; y: 34; width: 716; font.pixelSize: 46; text: board.question?.title ?? "" }
            S { x: 40; y: 104; width: 716; color: root.s.muted; font.pixelSize: 23; text: board.question?.line ?? "" }
            Row {
                x: 40; y: 172
                spacing: 14
                Repeater {
                    model: board.question ? [board.question.no, board.question.yes] : []
                    Rectangle {
                        id: answer
                        required property string modelData
                        required property int index
                        readonly property bool on: board.sure === (index === 1)
                        width: said.implicitWidth + 48; height: 46
                        color: on ? root.s.slab : "transparent"
                        border { width: 1; color: on ? root.s.acc : root.s.muted }
                        M { id: said; anchors.centerIn: parent; color: answer.on ? root.s.onSlab : root.s.fg; font.pixelSize: 18; text: answer.modelData }
                        MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: board.sure = answer.index === 1; onClicked: board.answer(answer.index === 1) }
                    }
                }
            }
        }
        Frame {
            visible: board.help
            x: 780; y: 420
            width: 1000; height: 540
            s: root.s
            crumbs: ["index", "keys"]
            note: "any key closes this"
            Repeater {
                model: board.keys
                Item {
                    id: hint2
                    required property var modelData
                    required property int index
                    x: 40 + 480 * (index >> 3); y: 30 + 56 * (index & 7)
                    Key { y: 4; s: root.s; text: hint2.modelData[0] }
                    S { x: 130; font.pixelSize: 23; text: hint2.modelData[1] }
                }
            }
        }
    }
}
