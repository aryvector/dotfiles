import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.core
import qs.services
import "signs.js" as Signs
import "skin.js" as Skin

// The dashboard: the status screen of a game, everything on one lean. What is to do are the quests, the one in focus is the main quest, the switches are
// the eight slots below. The figure on the slab says what matters now, and asks before something is closed.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var s: Skin.of(t, Look.light)
    readonly property var c: s.now
    readonly property real unit: Math.min(screen.height / 1440, screen.width / 2560)
    readonly property real wide: screen.width / unit
    readonly property real rise: (screen.height / unit - 1440) / 2      // the room above and below on a screen that is less wide
    readonly property var desk: board          // inside a component `board: board` would mean itself
    property real openedAt: Date.now()

    function leave() { if (Busy.sheet === "dashboard") Busy.sheet = "" }      // not the one that comes after it
    // Everything stands on one leaning sheet. Where x of the screen is on it, at the height y.
    function at(x, y) { return x - 0.2126 * (720 - y) }

    screen: bar.screen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins.top: 45 * Math.min(screen.height / 1440, screen.width / 2000)      // the bar
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-dashboard"
    HyprlandFocusGrab { active: true; windows: [root, root.bar]; onCleared: root.leave() }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "dashboard" } }

    // The main quest: what the focus is for, else what comes next.
    readonly property var main: Pomodoro.task ?? (Pomodoro.begun ? null : Todo.next ?? Todo.tasks[0] ?? null)
    readonly property var quests: board.tasks.filter(task => task !== main)
    function same(a, b) { return board.iso(a) === board.iso(b) }
    readonly property bool night: { const day = Weather.now?.daily; return !!day?.sunrise?.[0] && (board.now < new Date(day.sunrise[0]) || board.now > new Date(day.sunset[0])) }

    // What she says while there is no question: the first as a headline, the next one under it.
    readonly property var remarks: {
        const all = [], first = board.programs[0], late = Todo.tasks.filter(task => Todo.late(task)), next = Todo.next;
        if (first?.cpu >= 40) all.push(`${first.name} takes ${Math.round(first.cpu)} % and ${first.memory.toFixed(1)} gb.`);
        if (late.length) all.push(late.length === 1 ? `${late[0].what} is late.` : `${late.length} quests are late.`);
        if (next?.time && next.when - board.now < 3 * 3600000) all.push(`${next.what} is at ${Settings.time(next.when)}.`);
        if (Weather.rainWords) all.push(Weather.rainWords + ".");
        const full = Stats.disks.find(disk => disk.used / disk.all > 0.9);
        if (full) all.push(`${full.name} is nearly full.`);
        if (Updates.list.length) all.push(`${Updates.list.length} ${Updates.list.length === 1 ? "update waits" : "updates wait"}${Updates.restart ? ", then a restart" : ""}.`);
        if (Pomodoro.today) all.push(`${Pomodoro.today} focus done today.`);
        return all.length ? all : [Todo.tasks.length ? "nothing is urgent." : "nothing to do. good.", "t writes a new quest."];
    }

    component Say: Mono {          // to read, upright. sx: from here on the screen, lx: on the sheet, rx: up to here on the sheet, mx: round it
        property real sx: NaN
        property real lx: 0
        property real rx: NaN
        property real mx: NaN
        property real cy: 0
        t: root.s; up: true
        x: !isNaN(sx) ? root.at(sx, cy) : !isNaN(rx) ? rx - width : !isNaN(mx) ? mx - width / 2 : lx
        y: cy - height / 2
        elide: Text.ElideRight
        font.pixelSize: 18
    }
    component Big: Fitted {        // Anton, on the lean, as large as its room allows
        property real sx: NaN
        property real lx: 0
        property real rx: NaN
        property real mx: NaN
        property real cy: 0
        t: root.s
        room: 2000; least: Math.min(20, most)
        color: root.c.fg
        x: !isNaN(sx) ? root.at(sx, cy) : !isNaN(rx) ? rx - width : !isNaN(mx) ? mx - width / 2 : lx
        y: cy - height / 2
    }
    component Kanji: Text { property real cy: 0; y: cy - height / 2; color: root.c.fg; font { family: "Noto Sans CJK JP"; weight: Font.Black; pixelSize: 24 } }
    component Cap: Rectangle {     // a key, and which part it leads to
        id: cap
        property string part
        property string key: part
        property color fill: root.c.fg
        property color ink: root.c.bg
        readonly property bool lit: !!part && board.part === part
        property var act: () => part === "t" ? board.write() : part === "n" ? board.note() : board.goTo(part)
        width: Math.max(30, letter.implicitWidth + 16); height: 27
        antialiasing: true
        color: lit ? root.c.deep : fill
        Mono { id: letter; t: root.s; up: true; anchors.centerIn: parent; text: cap.key.toUpperCase(); color: cap.lit ? "#ffffff" : cap.ink; font { pixelSize: 17; bold: true } }
        MouseArea { anchors { fill: parent; margins: -8 } onClicked: cap.act() }
    }
    component Btn: Rectangle {
        id: btn
        property string text
        property string sign
        property bool on: false
        property color ink: root.c.fg       // on what it stands
        property color fill: root.c.acc
        property color word: root.c.black
        property int size: 25
        signal clicked
        width: name.implicitWidth + 34; height: 44
        antialiasing: true
        color: on ? fill : press.containsMouse ? ink : "transparent"
        border { width: on ? 0 : 2; color: ink }
        Display { id: name; t: root.s; visible: !!btn.text; anchors.centerIn: parent; text: btn.text; font.pixelSize: btn.size; color: btn.on ? btn.word : press.containsMouse ? root.c.bg : btn.ink }
        Sign { visible: !!btn.sign; anchors.centerIn: parent; width: 20; name: btn.sign; ink: name.color }
        MouseArea { id: press; anchors.fill: parent; hoverEnabled: true; onClicked: btn.clicked() }
    }
    component Entry: Slant {       // a field, upright
        id: entry
        property string what
        property color ink: root.c.fg
        lean: -0.2126
        height: 40
        BoardField {
            anchors.fill: parent
            board: root.desk; what: entry.what
            verticalAlignment: TextInput.AlignVCenter
            color: entry.ink; selectionColor: root.c.deep; selectedTextColor: "#ffffff"
            font { family: root.t.fonts.mono; pixelSize: 20; bold: true }
            cursorDelegate: Rectangle { width: 10; color: root.c.deep }
        }
    }
    component Tick: Item {
        id: tick
        required property var task
        property color ink: root.c.fg
        width: 24; height: 24
        Rectangle { anchors.fill: parent; antialiasing: true; color: tick.task?.done ? root.c.muted : near.containsMouse ? root.c.acc : "transparent"; border { width: tick.task?.done ? 0 : 3; color: tick.ink } }
        MouseArea { id: near; anchors { fill: parent; margins: -13 } hoverEnabled: true; onClicked: tick.task.done ? Todo.untick(tick.task) : Todo.tick(tick.task) }
    }

    FocusScope {
        id: face
        x: (root.wide - 2560) / 2 * root.unit
        y: root.rise * root.unit - root.margins.top
        width: 2560; height: 1440
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => board.key(event)
        Board { id: board; onLeave: root.leave() }
        Rectangle { x: -2000; y: -root.rise; width: 6560; height: 1440 + 2 * root.rise; color: root.c.bg; MouseArea { anchors.fill: parent; onClicked: board.stop() } }

        // ---- the slab, and the figure on it
        Item {
            NumberAnimation on x { from: 600; to: 0; duration: Look.motion === "none" ? 0 : 120; easing.type: Easing.OutQuad }
            Slant {
                y: -root.rise; width: 2560; height: 1440 + 2 * root.rise
                Rectangle { x: 1690; width: 3000; height: parent.height; antialiasing: true; color: root.c.slab }
            }
            // The figure is somebody's picture, cut out by tools/cutout.py: see wallpapers/others/README.md. Nothing lies on its face: the two
            // boxes below hide where it ends.
            Image { x: 2600 - width; y: 50; height: 900; width: height * implicitWidth / Math.max(1, implicitHeight); source: Look.picture("menu"); sourceSize.height: 1364; asynchronous: true; mipmap: true }
            Slant {      // the stripes lie on the figure: a shoulder ends under them
                y: -root.rise; width: 2560; height: 1440 + 2 * root.rise
                Rectangle { x: 600; width: 1091; height: parent.height; antialiasing: true; color: root.c.bg }
                Rectangle { x: 1560; width: 10; height: parent.height; antialiasing: true; color: root.c.fg }
                Rectangle { x: 1594; width: 46; height: parent.height; antialiasing: true; color: root.c.deep }
            }
        }

        Slant {
            id: sheet
            width: 2560; height: 1440

            // ==== left. The hour, the day and the weather
            Big { sx: 52; cy: 164; most: 168; room: 350; text: Settings.hour(board.now) + ":" + Qt.formatTime(board.now, "mm") }
            Big { sx: 430; cy: 119; most: 64; text: Settings.date(board.now, "ddd d MMM") }
            Kanji { x: root.at(436, cy); cy: 181; font.pixelSize: 26; text: "日月火水木金土"[board.now.getDay()] + "曜日" }
            Say { sx: 530; cy: 182; color: root.c.muted; text: "week " + board.week }
            Say { id: sky; sx: 430; cy: 219; width: Math.min(implicitWidth, 330); font.bold: true; text: Weather.now ? `${Math.round(Weather.now.current.temperature_2m)}° ${Weather.name(Weather.now.current.weather_code)}${Weather.feels ? ", feels " + Weather.feels : ""}` : Weather.place ? "no answer yet" : "no weather yet" }
            Repeater {
                model: Math.min(4, Weather.days.length)
                Item {
                    required property int index
                    readonly property var one: Weather.days[index] ?? Weather.days[0]
                    x: root.at(432 + index * 122, 256); y: 243; width: 120; height: 26
                    Say { cy: 13; color: root.c.muted; font.pixelSize: 17; text: one.at }
                    Sign { x: 38; y: 3; width: 20; name: Signs.sky(one.code, false); ink: root.c.fg }
                    Say { lx: 64; cy: 13; font { pixelSize: 17; bold: true } text: one.warm }
                }
            }
            Say { sx: 56; cy: 296; font.bold: true; text: "RAIN" }
            Say { sx: 56; cy: 321; width: 116; color: root.c.muted; font.pixelSize: 15; text: !Weather.now ? "not known" : Weather.rainWords.replace("rain ", "").split(",")[0] || "stays dry" }
            Repeater {
                model: Weather.rain.length
                Item {
                    required property int index
                    readonly property var one: Weather.rain[index] ?? ({ at: "", rain: 0 })
                    readonly property bool wet: one.rain >= 0.1
                    x: root.at(180 + index * 49, 300); y: 312
                    Rectangle { y: -height; width: 34; height: parent.wet ? Math.max(8, Math.min(46, parent.one.rain * 20)) : 4; antialiasing: true; color: !parent.wet ? root.c.line : parent.one.rain > 1.5 ? root.c.full : root.c.fg }
                    Say { mx: 13; cy: 14; color: parent.wet ? root.c.fg : root.c.muted; font.pixelSize: 16; text: parent.one.at }
                }
            }

            // ---- the quests
            Cap { x: root.at(56, 386); y: 372; part: "t" }
            Big { id: quests; sx: 104; cy: 388; most: 84; text: "quests" }
            Kanji { x: quests.x + quests.width + 14; cy: 412; text: "依頼" }
            Big { rx: 900; cy: 408; most: 36; color: root.c.accText; text: Todo.tasks.length ? Todo.tasks.length + " left" : "all done" }
            Rectangle { x: -900; y: 446; width: 1815; height: 62; antialiasing: true; color: root.c.card; border { width: board.typing === "new" ? 3 : 0; color: root.c.acc } }
            Say { sx: 66; cy: 476; color: root.c.accText; font { pixelSize: 28; bold: true } text: "+" }
            Say { visible: board.typing !== "new"; sx: 104; cy: 477; color: root.c.muted; font.pixelSize: 20; text: "new quest: fri 18:00 call home" }
            MouseArea { x: -300; y: 446; width: 1215; height: 62; cursorShape: Qt.IBeamCursor; onClicked: board.write() }
            Entry { x: root.at(104, 477); y: 457; width: 730 - (meaning.text ? meaning.width + 14 : 0); what: "new" }
            Say { id: meaning; rx: 890; cy: 477; color: root.c.accText; font { pixelSize: 17; bold: true } text: board.typing === "new" ? board.meaning : "" }

            // ---- the main quest, with its clock
            Rectangle { x: -900; y: 532; width: 1829; height: 156; antialiasing: true; color: root.c.deep }
            Rectangle {
                id: chief
                readonly property bool mine: !!root.main && board.task === root.main
                readonly property bool edits: board.typing === "edit" && board.edited === root.main
                x: -900; y: 520; width: 1815; height: 156
                antialiasing: true
                color: root.c.acc
                border { width: mine ? 6 : 0; color: root.c.fg }
            }
            MouseArea { x: -100; y: 584; width: 640; height: 88; enabled: !!root.main; cursorShape: Qt.IBeamCursor; onClicked: board.edit(root.main) }
            Cap { x: root.at(56, 550); y: 536; part: "f"; fill: root.c.black; ink: root.c.acc }
            Tick { visible: !!root.main; x: root.at(100, 550); y: 538; ink: root.c.black; task: root.main }
            Say { sx: 138; cy: 550; width: 440; color: root.c.black; font.bold: true; text: (Pomodoro.task ? "FOCUS" : Pomodoro.begun ? Pomodoro.name.toUpperCase() : root.main ? "NEXT" : "FOCUS") + (root.main?.when ? "  // " + (Todo.late(root.main) ? "late, " : "") + board.when(root.main) : "") }
            Big { visible: !chief.edits; sx: 56; cy: 624; most: 68; least: 32; room: 530; color: root.c.black; text: root.main?.what ?? (Pomodoro.begun ? Pomodoro.about : "nothing to do") }
            Loader { active: chief.edits; x: root.at(56, 624); y: 604; sourceComponent: Entry { width: 520; ink: root.c.black; what: "edit" } }
            Big { mx: 740; cy: 578; most: 86; color: root.c.black; text: Pomodoro.time }
            Btn { x: 640; y: 628; width: 92; height: 38; size: 22; on: true; fill: root.c.black; word: root.c.acc; text: Pomodoro.running ? "pause" : Pomodoro.begun ? "go on" : "start"; onClicked: !Pomodoro.begun && root.main ? Pomodoro.on(root.main) : Pomodoro.toggle() }
            Btn { visible: Pomodoro.begun; x: 744; y: 628; width: 112; height: 38; size: 22; ink: root.c.black; text: Pomodoro.task ? "finish" : "reset"; onClicked: Pomodoro.task ? Pomodoro.finish() : Pomodoro.reset() }

            ListView {
                id: list
                x: -900; y: 700; width: 1815; height: 364
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: root.quests.length          // a number: the list stays where it is when one changes
                readonly property int at: root.quests.indexOf(board.task)
                onAtChanged: if (at >= 0) positionViewAtIndex(at, ListView.Contain)
                delegate: Item {
                    id: quest
                    required property int index
                    readonly property var task: root.quests[index] ?? null
                    readonly property bool mine: !!task && board.task === task
                    readonly property bool edits: board.typing === "edit" && board.edited === task
                    readonly property bool soon: !!task?.when && !task.done && (root.same(task.when, board.now) || Todo.late(task))
                    readonly property color ink: mine ? root.c.bg : task?.done ? root.c.muted : root.c.fg
                    function on(x) { return root.at(x, list.y + y - list.contentY + 26) - list.x }      // stays under the one above it
                    width: list.width; height: 52
                    Rectangle { anchors.fill: parent; antialiasing: true; color: quest.mine ? root.c.fg : over.hovered ? root.c.line : quest.index % 2 ? "transparent" : root.c.card }
                    HoverHandler { id: over }
                    Tick { x: quest.on(58); y: 14; ink: quest.ink; task: quest.task }
                    Say { visible: !quest.edits; lx: quest.on(104); cy: 26; width: Math.min(implicitWidth, due.x - lx - 20); color: quest.ink; font { pixelSize: 20; bold: quest.soon || board.part === "d" && !!quest.task?.when && root.same(quest.task.when, board.day); strikeout: quest.task?.done ?? false } text: quest.task?.what ?? "" }
                    MouseArea { x: quest.on(94); width: 640; height: 52; cursorShape: Qt.IBeamCursor; onClicked: board.edit(quest.task) }
                    Big { id: due; visible: !quest.edits; rx: 1776 - (over.hovered ? 34 : 0); cy: 27; most: 27; color: quest.mine ? root.c.bg : quest.soon ? root.c.accText : quest.ink; text: quest.task?.done ? "done" : (Todo.late(quest.task) ? "late " : "") + board.when(quest.task) }
                    Sign { visible: over.hovered && !quest.edits; x: 1782; y: 18; width: 17; name: "x"; ink: quest.ink; MouseArea { anchors { fill: parent; margins: -12 } onClicked: Todo.remove(quest.task) } }
                    Loader { active: quest.edits; x: quest.on(104); y: 6; sourceComponent: Entry { width: 680; ink: quest.ink; what: "edit" } }
                }
            }
            Say { readonly property int below: root.quests.length - Math.round((list.contentY + list.height) / 52); visible: below > 0; rx: 876; cy: 1075; color: root.c.muted; font.pixelSize: 14; text: below + " more below" }

            // ---- the memo
            Rectangle { x: -900; y: 1086; width: 1815; height: 216; antialiasing: true; color: root.c.fg; border { width: board.typing === "note" ? 5 : 0; color: root.c.acc } }
            Cap { x: root.at(56, 1116); y: 1102; part: "n"; fill: root.c.bg; ink: root.c.fg }
            Big { id: memo; sx: 100; cy: 1116; most: 38; color: root.c.bg; text: "memo" }
            Say { lx: memo.x + memo.width + 16; cy: 1118; color: root.c.bg; opacity: 0.7; font.pixelSize: 16; text: Memo.trouble || (board.typing === "note" ? "kept while you write, esc is back" : Memo.text ? "" : "nothing written yet") }
            Slant {
                lean: -0.2126
                x: root.at(100, 1218); y: 1146; width: 700; height: 146
                Flickable {
                    id: leaf
                    anchors.fill: parent
                    clip: true
                    contentHeight: Math.max(height, note.implicitHeight)
                    boundsBehavior: Flickable.StopAtBounds
                    BoardText {
                        id: note
                        board: root.desk
                        width: leaf.width; height: leaf.contentHeight
                        color: root.c.bg; selectionColor: root.c.deep
                        font { family: root.t.fonts.mono; pixelSize: 20 }
                        onCursorRectangleChanged: if (writes) leaf.contentY = Math.max(0, Math.min(cursorRectangle.y, Math.max(leaf.contentY, cursorRectangle.y + cursorRectangle.height - leaf.height)))
                        cursorDelegate: Rectangle { visible: note.writes; width: 10; color: root.c.deep }
                    }
                }
            }

            // ==== middle. The month
            Cap { x: 980; y: 88; part: "d" }
            Big { id: month; lx: 1026; cy: 102; most: 64; room: 270; text: Settings.date(board.day, "MMMM") }
            Kanji { x: month.x + month.width + 14; cy: 116; text: ["一", "二", "三", "四", "五", "六", "七", "八", "九", "十", "十一", "十二"][board.day.getMonth()] + "月" }
            Say { visible: board.day.getFullYear() !== board.now.getFullYear(); lx: month.x + month.width + 14; cy: 88; font { pixelSize: 16; bold: true } text: board.day.getFullYear() }
            function turn(by) { const to = new Date(board.day.getFullYear(), board.day.getMonth() + by, 1); board.pick(by && root.same(new Date(to.getFullYear(), to.getMonth(), board.now.getDate()), board.now) ? new Date() : to) }
            Btn { x: 1420; y: 80; width: 44; text: "‹"; onClicked: sheet.turn(-1) }
            Btn { x: 1476; y: 80; width: 44; text: "›"; onClicked: sheet.turn(1) }
            Repeater { model: Settings.weekdays; Say { required property string modelData; required property int index; mx: 1016 + index * 78; cy: 156; color: root.c.muted; font.pixelSize: 17; text: modelData.toUpperCase() } }
            Repeater {
                model: 42
                Rectangle {
                    id: cell
                    required property int index
                    readonly property var one: board.month[index]
                    readonly property color ink: one.marked ? "#ffffff" : one.today ? root.c.black : one.inside ? root.c.fg : root.c.muted
                    x: 980 + index % 7 * 78; y: 172 + Math.floor(index / 7) * 55; width: 72; height: 49
                    antialiasing: true
                    color: one.marked ? root.c.deep : one.today ? root.c.acc : near.containsMouse ? root.c.line : one.inside ? root.c.card : "transparent"
                    border { width: one.picked ? 4 : one.inside ? 0 : 1; color: one.picked ? root.c.fg : root.c.line }
                    Big { mx: 34; cy: 25; most: 32; color: cell.ink; text: cell.one.date.getDate() }
                    Repeater { model: Math.min(2, cell.one.tasks); Rectangle { required property int index; x: 60; y: 6 + index * 19; width: 6; height: 15; antialiasing: true; color: cell.one.today && !cell.one.marked ? root.c.black : cell.one.marked ? "#ffffff" : root.c.full } }
                    MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; onClicked: board.pick(cell.one.date); onDoubleClicked: board.open(cell.one.date); onWheel: event => board.move(event.angleDelta.y > 0 ? -7 : 7) }
                }
            }
            Rectangle { visible: board.typing === "day"; x: 980; y: 502; width: 540; height: 50; antialiasing: true; color: root.c.card; border { width: 3; color: root.c.acc } }
            Say { id: dated; visible: board.typing === "day"; lx: 996; cy: 527; color: root.c.accText; font { pixelSize: 16; bold: true } text: board.meaning }
            Entry { visible: board.typing === "day"; x: dated.x + dated.width + 12; y: 507; width: 1506 - x; what: "day" }
            Say {
                readonly property var there: board.on(board.day).filter(task => !task.done)
                visible: board.typing !== "day"; lx: 980; cy: 522; width: 540
                color: board.part === "d" ? root.c.fg : root.c.muted; font.pixelSize: 16
                text: board.part !== "d" ? "a click opens a day, a second one writes on it" : Settings.date(board.day, "ddd d MMM").toLowerCase() + ": " + (there.map(task => task.what).join(", ") || "free, enter writes on it")
            }

            // ---- the song
            Cap { x: 980; y: 572; key: "space"; act: () => Media.toggle() }
            Big { id: listen; lx: 1072; cy: 588; most: 64; text: "listen" }
            Kanji { x: listen.x + listen.width + 14; cy: 604; text: "聴く" }
            Say {
                readonly property var all: Mpris.players.values
                visible: all.length > 1; rx: 1520; cy: 604; font.bold: true; color: whose.containsMouse ? root.c.accText : root.c.fg
                text: Notifs.clean(Media.player?.identity ?? "", 14).toLowerCase() + " ›"
                MouseArea { id: whose; anchors { fill: parent; margins: -8 } hoverEnabled: true; onClicked: Media.chosen = parent.all[(parent.all.indexOf(Media.player) + 1) % parent.all.length].dbusName }
            }
            Rectangle { x: 980; y: 634; width: 540; height: 112; antialiasing: true; color: root.c.deep }
            Big { lx: 1002; cy: 668; most: 38; least: 22; room: 494; color: "#ffffff"; text: Media.player ? Media.title : "silence" }
            Say { lx: 1002; cy: 716; width: 494; color: "#ffffff"; text: Media.player ? [Media.artist, Media.time].filter(word => word).join(", ") : "play a song to see it here" }
            Seek { x: 980; y: 758; width: 540; height: 24; count: 42; lean: 0; t: root.s }
            Big { lx: 980; cy: 822; most: 29; least: 18; room: 540; text: Lyrics.line }
            Big { lx: 980; cy: 866; most: 27; least: 18; room: 290; color: root.c.muted; text: Lyrics.next }
            Btn { x: 1288; y: 846; width: 60; sign: "prev"; opacity: Media.canPrevious ? 1 : 0.35; onClicked: Media.previous() }
            Btn { x: 1358; y: 846; width: 92; size: 22; on: true; opacity: Media.player ? 1 : 0.35; text: Media.playing ? "pause" : "play"; onClicked: Media.toggle() }
            Btn { x: 1460; y: 846; width: 60; sign: "next"; opacity: Media.canNext ? 1 : 0.35; onClicked: Media.next() }

            // ---- the sound
            Cap { x: 980; y: 916; part: "v" }
            Big { lx: 1026; cy: 930; most: 42; text: "sound" }
            Say { rx: 1520; cy: 936; width: Math.min(implicitWidth, 330); font.bold: true; color: out.containsMouse ? root.c.accText : root.c.fg; text: Audio.name(Audio.speaker).toLowerCase() + (Audio.speakers.length > 1 ? " ›" : ""); MouseArea { id: out; anchors { fill: parent; margins: -8 } hoverEnabled: true; onClicked: board.output() } }
            Repeater {
                model: Math.min(4, board.voices.length)
                Item {
                    id: voice
                    required property int index
                    readonly property int first: board.part === "v" ? 4 * Math.floor(board.at / 4) : 0
                    readonly property var one: board.voices[first + index] ?? null
                    visible: !!one
                    x: 980; y: 964 + index * 42; width: 540; height: 38
                    Rectangle { visible: board.part === "v" && board.at === voice.first + voice.index; anchors { fill: parent; leftMargin: -10; rightMargin: -10 } antialiasing: true; color: root.c.line; border { width: 2; color: root.c.acc } }
                    Say { cy: 19; width: 118; font { pixelSize: 17; bold: voice.first + voice.index === 0 } text: voice.one?.name ?? "" }
                    Track { x: 126; y: 7; width: 322; height: 24; count: 24; lean: 0; t: root.s; full: voice.first + voice.index ? root.c.fg : root.c.full; dim: voice.one?.muted ?? false; value: voice.one?.volume ?? 0; onMoved: value => { board.goTo("v"); board.at = voice.first + voice.index; board.loud(voice.one, value) } }
                    Say { rx: 540; cy: 19; color: voice.one?.muted ? root.c.muted : root.c.fg; font.bold: true; text: voice.one?.muted ? "muted" : Math.round(100 * (voice.one?.volume ?? 0)) + "%"; MouseArea { anchors { fill: parent; margins: -8 } onClicked: board.mute(voice.one) } }
                }
            }

            // ---- the last screenshots
            Cap { x: 980; y: 1150; part: "s" }
            Say { lx: 1024; cy: 1164; width: 496; color: Shots.said ? root.c.accText : root.c.muted; font.pixelSize: 16; text: Shots.said || (board.shot ? board.shot.when + ": enter copies, e draws, o opens" : board.shots.length ? "screenshots, the newest " + board.shots[0].when : "no screenshots yet") }
            Repeater {
                model: Math.min(3, board.shots.length)
                Item {
                    id: photo
                    required property int index
                    readonly property int first: board.part === "s" ? Math.max(0, Math.min(board.shots.length - 3, board.at - 1)) : 0
                    readonly property var one: board.shots[first + index] ?? null
                    readonly property bool mine: !!one && board.shot === one
                    x: 980 + index * 184; y: 1190; width: 174; height: 112
                    clip: true
                    Rectangle { anchors.fill: parent; antialiasing: true; color: root.c.card }
                    Slant { lean: -0.2126; x: -14; width: 202; height: 112; Image { anchors.fill: parent; source: photo.one?.url ?? ""; sourceSize.width: 400; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false } }
                    Rectangle { anchors.fill: parent; antialiasing: true; color: "transparent"; border { width: photo.mine ? 7 : 3; color: photo.mine ? root.c.acc : root.c.fg } }
                    MouseArea { anchors.fill: parent; onClicked: { board.goTo("s"); board.at = photo.first + photo.index } onDoubleClicked: board.run() }
                }
            }

            // ==== right. The machine, and who keeps it busy
            Rectangle { x: 1569; y: 934; width: 3000; height: 390; antialiasing: true; color: root.c.deep }
            Rectangle { x: 1585; y: 826; width: 970; height: 206; antialiasing: true; color: root.c.bg; border { width: 4; color: root.c.fg } }
            Rectangle { x: 1617; y: 800; width: 262; height: 52; antialiasing: true; color: root.c.fg }
            Cap { x: 1630; y: 812; part: "p"; fill: root.c.bg; ink: root.c.fg }
            Big { id: system; lx: 1672; cy: 826; most: 32; color: root.c.bg; text: "system" }
            Kanji { x: system.x + system.width + 12; cy: 828; color: root.c.bg; text: "状態" }
            Say { rx: 2527; cy: 847; color: root.c.muted; font.pixelSize: 15; text: Net.online ? `net ${Net.rate} mb/s down, ${Net.up} up` : "no connection" }
            Repeater {
                id: machine
                function load(name, load, heat) { return { name, value: load / 100 || 0, says: isNaN(load) ? "not known" : Math.round(load) + "%" + (isNaN(heat) ? "" : " " + Math.round(heat) + "°") } }
                readonly property var rows: [load("cpu", Stats.cpu, Stats.cpuHeat), load("gpu", Stats.gpu, Stats.gpuHeat), { name: "mem", value: Stats.memory / Math.max(1, Stats.memoryAll), says: `${Stats.memory.toFixed(1)}/${Math.round(Stats.memoryAll)} gb` },
                    ...Stats.disks.slice(0, 2).map(disk => ({ name: disk.path === "/" ? "disk" : disk.name, value: disk.used / disk.all, says: Math.round(disk.all - disk.used) + " gb free", path: disk.path }))]
                readonly property real each: (914 + 28) / rows.length      // four or five, over the whole box
                model: rows.length
                Item {
                    id: meter
                    required property int index
                    readonly property var one: machine.rows[index] ?? machine.rows[0]
                    x: 1613 + index * machine.each; y: 864; width: machine.each - 28; height: 48
                    Big { cy: 15; most: 26; room: parent.width - free.width - 8; least: 15; text: meter.one.name }
                    Say { id: free; rx: parent.width; cy: 16; font { pixelSize: 16; bold: true } text: meter.one.says }
                    Track { y: 32; width: parent.width; height: 16; count: 16; lean: 0; fixed: true; t: root.s; value: meter.one.value; full: value > 0.8 ? root.c.alarm : root.c.full }
                    MouseArea { anchors.fill: parent; enabled: !!meter.one.path; cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: { root.leave(); Quickshell.execDetached(["xdg-open", meter.one.path]) } }
                }
            }
            Repeater {
                model: board.programs.length
                Item {
                    id: work
                    required property int index
                    readonly property var one: board.programs[index] ?? null
                    readonly property bool first: board.part === "p" ? board.at === index : index === 0
                    readonly property color ink: first ? root.c.bg : root.c.fg
                    visible: !!one
                    x: 1613 + index * 185.4; y: 930; width: 172; height: 78
                    Rectangle { visible: work.first; x: -9; y: 9; width: parent.width; height: parent.height; antialiasing: true; color: root.c.deep }
                    Rectangle { anchors.fill: parent; antialiasing: true; color: work.first ? root.c.fg : over.containsMouse ? root.c.line : root.c.card }
                    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: { board.goTo("p"); board.at = work.index } onDoubleClicked: board.run() }
                    Slant { lean: -0.2126; x: 10; y: 14; width: 50; height: 50; Emblem { anchors.fill: parent; t: root.s; on: work.first; app: work.one ?? ({ name: " ", emblem: "", icon: "" }) } }
                    Big { lx: 68; cy: 24; most: 25; least: 15; room: 74; color: work.ink; text: work.one?.name ?? "" }
                    Big { lx: 68; cy: 54; most: 22; color: work.ink; text: Math.round(work.one?.cpu ?? 0) + "%" }
                    Say { rx: 163; cy: 57; color: work.first ? work.ink : root.c.muted; font { pixelSize: 13; bold: work.first } text: (work.one?.memory ?? 0).toFixed(1) + "gb" }
                    Sign { x: 149; y: 9; width: 14; name: "x"; ink: cut.containsMouse ? work.first ? root.c.deep : root.c.accText : work.ink; MouseArea { id: cut; anchors { fill: parent; margins: -9 } hoverEnabled: true; onClicked: work.close() } }
                    function close() { board.goTo("p"); board.at = index; Busiest.ask(one) }
                }
            }
            Say { visible: !board.programs.length; lx: 1613; cy: 966; color: root.c.muted; text: "counting" }

            // ==== what she says
            Item {
                id: talk
                readonly property var q: board.question
                x: 1585; y: 1074; width: 1016; height: 236
                Rectangle { anchors.fill: parent; antialiasing: true; color: root.c.bg; border { width: 4; color: root.c.fg } }
                Rectangle { x: 32; y: -26; width: 210; height: 52; antialiasing: true; color: talk.q ? root.c.alarm : root.c.fg; Big { mx: 105; cy: 26; most: 29; color: talk.q ? root.c.black : root.c.bg; text: talk.q ? "she asks" : "she says" } }
                Big { lx: 44; cy: 70; most: talk.q ? 56 : 50; least: 26; room: 920; text: talk.q?.title ?? root.remarks[0] }
                Say { lx: 44; cy: 122; width: 900; font.pixelSize: 20; text: talk.q?.line ?? root.remarks[1] ?? "" }
                Say { visible: !talk.q && root.remarks.length > 2; lx: 44; cy: 150; width: 900; color: root.c.muted; font.pixelSize: 20; text: root.remarks[2] ?? "" }
                Btn { id: no; visible: !!talk.q; x: 44; y: 150; height: 62; size: 36; on: !board.sure; text: talk.q?.no ?? ""; onClicked: board.answer(false) }
                Btn { id: yes; visible: !!talk.q; x: no.x + no.width + 20; y: 150; height: 62; size: 36; on: board.sure; text: talk.q?.yes ?? ""; onClicked: board.answer(true) }
                Say { visible: !!talk.q; lx: yes.x + yes.width + 24; cy: 168; color: root.c.muted; font.pixelSize: 16; text: "← →  choose" }
                Say { visible: !!talk.q; lx: yes.x + yes.width + 24; cy: 194; color: root.c.muted; font.pixelSize: 16; text: "enter  do it, esc  back" }
                Item {      // updates
                    visible: !talk.q
                    y: 172; width: parent.width; height: 50
                    Rectangle { visible: board.part === "u"; x: 32; width: 560; height: 52; antialiasing: true; color: "transparent"; border { width: 3; color: root.c.acc } }
                    Cap { x: 44; y: 12; part: "u"; fill: root.c.acc; ink: root.c.black }
                    Big { id: news; lx: 88; cy: 26; most: 33; room: 230; text: Updates.busy ? "looking" : Updates.state === "failed" ? "no answer" : Updates.state !== "known" ? "not known" : !Updates.list.length ? "up to date" : Updates.list.length + (Updates.list.length === 1 ? " update" : " updates"); MouseArea { anchors { fill: parent; margins: -8 } enabled: Updates.list.length > 0; onClicked: Busy.toggle("config", "updates") } }
                    Say { visible: Updates.list.length > 0 && Updates.restart; lx: news.x + news.width + 16; cy: 29; color: root.c.muted; font.pixelSize: 16; text: "then a restart" }
                    Btn { visible: Updates.list.length > 0; x: 456; y: 4; width: 124; on: true; text: "install"; onClicked: { board.goTo("u"); Updates.install() } }
                }
            }
        }

        // ---- the town: set where it stands
        Town { x: sky.width + 446; y: 200; width: open ? 330 : 170; t: root.t; size: 16; ink: root.c.muted }

        // ==== the eight slots
        Rectangle { x: -2000; y: 1324; width: 6560; height: 116 + root.rise; color: root.c.card; Rectangle { width: parent.width; height: 3; color: root.c.fg } }
        Repeater {
            model: 8
            Slant {
                id: slot
                required property int index
                readonly property var one: board.switches[index]
                readonly property color ink: one.on ? root.c.black : root.c.fg
                x: 47 + index * 276; y: 1346; width: 249; height: 72
                opacity: one.here ? 1 : 0.4
                Rectangle { anchors.fill: parent; antialiasing: true; color: slot.one.on ? root.c.acc : over.containsMouse ? root.c.line : root.c.bg; border { width: slot.one.on ? 0 : 2; color: over.containsMouse ? root.c.fg : root.c.muted } }
                Big { lx: 14; cy: 36; most: 40; color: slot.ink; text: slot.index + 1 }
                Sign { x: 50; y: 22; width: 28; name: ({ bluetooth: "bt", quiet: "dnd", night: "moon", light: "sun", power: "bolt" })[slot.one.name] ?? slot.one.name; ink: slot.ink }
                Big { lx: 92; cy: 25; most: 26; room: 140; color: slot.ink; text: slot.one.label }
                Say { lx: 92; cy: 52; width: 140; color: slot.one.on ? root.c.black : root.c.muted; font { pixelSize: 16; bold: slot.one.on } text: slot.one.detail }
                MouseArea { id: over; anchors.fill: parent; enabled: slot.one.here; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? slot.one.more() : slot.one.press() }
            }
        }
        Slant {
            x: 2276; y: 1346; width: 260; height: 72
            Cap { y: 4; key: "esc"; act: () => root.leave() }
            Say { lx: 62; cy: 18; color: root.c.muted; font.pixelSize: 16; text: "close" }
            Cap { y: 42; key: "?"; act: () => board.help = true }
            Say { lx: 62; cy: 56; color: root.c.muted; font.pixelSize: 16; text: "all keys" }
        }

        // ---- the keys
        Rectangle { visible: board.help; x: -2000; y: -root.rise; width: 6560; height: 1440 + 2 * root.rise; color: "#b3000000"; MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: board.help = false } }
        Plate {
            visible: board.help
            t: root.s
            x: 700; y: 380; width: 1160; height: 640
            Big { lx: 60; cy: 70; most: 76; text: "keys" }
            Say { rx: 1100; cy: 80; color: root.c.muted; text: "any key closes this" }
            Repeater {
                model: board.keys
                Item {
                    id: hint
                    required property var modelData
                    required property int index
                    x: 60 + 520 * (index >> 3); y: 150 + 56 * (index & 7)
                    Cap { key: hint.modelData[0]; act: () => {} }
                    Say { lx: 130; cy: 14; text: hint.modelData[1] }
                }
            }
        }
    }
}
