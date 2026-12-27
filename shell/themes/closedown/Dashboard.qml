import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.core
import qs.services

// The dashboard: the whole card over the windows, with the lamp lit. The day is in the lamp: the hour, the days and the focus. The
// small circles in the corners of the card are the eight switches. On the left what is outside, to do, noted and photographed, on
// the right what plays, how loud, and the machine with who works in it.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property var onLamp: Object.assign({}, t.dark, t.light)
    readonly property color ink: "#0a0a08"
    // On an upright screen the lamp stands between the blocks and not beside them.
    readonly property bool tall: screen.width < 1.2 * screen.height
    readonly property real unit: tall ? Math.min(screen.width / 1500, screen.height / 2660) : screen.height / 1440
    readonly property real wide: screen.width / unit
    readonly property var at: tall ? { left: wide / 2 - 576, right: wide / 2 + 24, top: 52, lamp: 1350, low: 1964 }
        : { left: 56, right: wide - 608, top: 52, lamp: 720, low: 0 }
    // The corners, from the middle of the lamp: the circle outside, the one beside it, above, below.
    readonly property real far: tall ? 600 : Math.min(600, wide / 2 - 664)
    readonly property var desk: board          // inside a component `board: board` would mean itself
    // What the focus is for, else what comes next.
    readonly property var main: Pomodoro.task ?? (Pomodoro.begun ? null : Todo.next ?? Todo.tasks[0] ?? null)
    property real openedAt: Date.now()
    property bool full: false              // the many small bars come a frame after the rest, so that it opens at once
    Timer { running: true; interval: 16; onTriggered: root.full = true }
    function leave() { if (Busy.sheet === "dashboard") Busy.sheet = "" }      // not the one that comes after it

    screen: bar.screen
    color: "black"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    margins.bottom: bar.exclusiveZone
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-dashboard"
    HyprlandFocusGrab { active: true; windows: [root, root.bar]; onCleared: root.leave() }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "dashboard" } }

    FileView { id: up; path: "/proc/uptime"; blockLoading: true; printErrors: false }
    Connections { target: board; function onNowChanged() { up.reload() } }
    readonly property int minutes: Math.floor(parseFloat(up.text()) / 60) || 0

    function until(date) {
        const m = Math.round((date - board.now) / 60000), h = Math.floor(m / 60);
        return h < 1 ? `${m} min` : h < 48 ? `${h} h ${String(m % 60).padStart(2, "0")}` : `${Math.round(h / 24)} days`;
    }

    component Small: Mono { t: root.t; color: root.c.muted; font.pixelSize: 18; height: 26 }
    component Said: Mono { t: root.t; color: root.c.fg; font { pixelSize: 20; bold: true } height: 38 }
    component Ink: Mono { t: root.t; color: root.ink; height: 38; font { pixelSize: 20; bold: true } }
    component Cap: Key { t: root.t; ink: root.c.fg; size: 18; button: true }
    // A solid block, so the lines of the card stop at it. Its head has the key of the part, filled while the part has the keys.
    component Block: Rectangle {
        id: block
        property string key
        property string head
        property string note
        property bool opens: false
        signal clicked
        default property alias content: inside.data
        width: 552
        color: root.c.bg
        MouseArea { anchors.fill: parent; onClicked: board.stop() }
        Item {
            id: inside
            x: 16; y: 16; width: 520; height: block.height - 32
            Cap { id: cap; visible: block.key; text: block.key; on: board.part === block.key; onClicked: block.key === "t" ? board.write() : block.key === "n" ? board.note() : board.goTo(block.key) }
            Small { id: name; x: block.key ? cap.width + 12 : 0; height: 28; text: "// " + block.head }
            Small {
                anchors.right: parent.right; width: Math.min(implicitWidth, parent.width - name.x - name.width - 20); height: 28
                text: block.note
                font.underline: more.containsMouse
                MouseArea { id: more; anchors.fill: parent; enabled: block.opens; hoverEnabled: enabled; onClicked: block.clicked() }
            }
        }
    }
    component Field: BoardField {
        id: field
        property color ink: root.c.fg
        board: root.desk
        verticalAlignment: TextInput.AlignVCenter
        color: ink; selectionColor: root.t.dark.acc; selectedTextColor: root.ink
        font { family: root.t.fonts.mono; pixelSize: 20; bold: true }
        cursorDelegate: Rectangle { visible: field.activeFocus; width: 11; color: root.t.dark.acc; opacity: 0.8 }
    }
    component Cross: Mono {              // takes a line away
        id: cross
        signal pressed
        t: root.t
        height: 38
        text: "×"; font { pixelSize: 24; bold: true }
        color: gone.containsMouse ? root.c.fg : root.c.muted
        MouseArea { id: gone; anchors { fill: parent; leftMargin: -8; rightMargin: -8 } hoverEnabled: true; onClicked: cross.pressed() }
    }
    component Mine: Rectangle { x: -16; width: 552; height: parent.height; color: root.c.ghost; Rectangle { width: 6; height: parent.height; color: root.c.accText } }      // the line that has the keys

    FocusScope {
        id: page
        width: root.wide
        height: root.screen.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => board.key(event)
        Board { id: board; onLeave: root.leave() }

        Card { id: card; t: root.t; c: root.c; light: Look.light; width: parent.width; height: parent.height; centre: root.at.lamp; radius: root.tall ? 590 : Math.min(660, middle - 620); picture: root.t.dir + "art/lamp.jpg" }
        MouseArea { anchors.fill: parent; onPressed: board.stop() }      // a click beside a field leaves it
        Hours { t: root.t; c: root.c; width: parent.width }

        // ---- the day, in the lamp
        Item {
            id: lamp
            x: card.middle - 420; y: card.centre - 720
            width: 840; height: 1440
            scale: card.radius / 660
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 104
                Repeater {
                    model: [Settings.hour(board.now), ":", Qt.formatTime(board.now, "mm")]
                    Anton { required property string modelData; t: root.t; text: modelData; color: root.ink; elide: Text.ElideNone; font { pixelSize: 214; letterSpacing: 3 } }
                }
                Anton { t: root.t; visible: text; leftPadding: 16; text: Settings.half(board.now); color: root.ink; font.pixelSize: 80 }
            }
            Ink { anchors.horizontalCenter: parent.horizontalCenter; y: 326; height: 44; text: Settings.date(board.now, "dddd d MMMM").toLowerCase() + " · " + "日月火水木金土"[board.now.getDay()] + "曜日 · week " + board.week; font.pixelSize: 27 }
            Ink { anchors.horizontalCenter: parent.horizontalCenter; y: 368; width: Math.min(implicitWidth, 820); text: Todo.next ? "next " + (Todo.next.time ? Settings.time(Todo.next.when) + " " : "") + Todo.next.what + " · in " + root.until(Todo.next.when) : "nothing planned" }

            // the days
            Item {
                id: days
                y: 424; width: parent.width
                function turn(by) { const to = new Date(board.day.getFullYear(), board.day.getMonth() + by, 1); board.pick(to.getFullYear() === board.now.getFullYear() && to.getMonth() === board.now.getMonth() ? new Date() : to) }
                Cap { id: dcap; ink: root.ink; size: 20; text: "d"; on: board.part === "d"; onClicked: board.goTo("d") }
                Ink { x: dcap.width + 14; height: 31; text: Settings.date(board.day, "MMMM yyyy").toLowerCase(); font.pixelSize: 22 }
                Row {
                    anchors.right: parent.right
                    spacing: 10
                    Cap { ink: root.ink; size: 20; text: "←"; onClicked: days.turn(-1) }
                    Cap { ink: root.ink; size: 20; text: "today"; onClicked: board.pick(new Date()) }
                    Cap { ink: root.ink; size: 20; text: "→"; onClicked: days.turn(1) }
                }
                Repeater { model: Settings.weekdays; Mono { required property string modelData; required property int index; t: root.t; x: index * 120; y: 38; width: 120; height: 34; horizontalAlignment: Text.AlignHCenter; text: modelData; color: "#3a4037"; font.pixelSize: 20 } }
                Repeater {
                    model: 42
                    Rectangle {
                        id: cell
                        required property int index
                        readonly property var one: board.month[index]
                        readonly property bool past: one.date < board.now
                        readonly property bool odd: (index + Math.floor(index / 7)) % 2 === 0
                        readonly property bool lit: one.today || one.marked
                        x: index % 7 * 120; y: 74 + Math.floor(index / 7) * 56
                        width: 120; height: 56
                        color: lit ? root.t.dark.acc : !one.inside ? "transparent" : past ? odd ? root.onLamp.pastOdd : root.onLamp.past : odd ? root.onLamp.castOdd : root.onLamp.cast
                        Mono { t: root.t; anchors.centerIn: parent; text: cell.one.date.getDate(); color: cell.lit ? root.ink : !cell.one.inside ? "#3a4037" : cell.past ? root.onLamp.onPast : root.ink; font { pixelSize: 22; bold: cell.one.inside } }
                        Rectangle { visible: cell.one.tasks > 0; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 8; width: 20 * Math.min(4, cell.one.tasks); height: 4; color: cell.lit || !cell.one.inside || !cell.past ? root.ink : root.t.dark.acc }
                        Rectangle { visible: cell.one.picked || near.containsMouse; anchors.fill: parent; color: "transparent"; border { width: cell.one.picked ? 5 : 2; color: cell.past && !cell.lit && cell.one.inside ? "#ffffff" : root.ink } }
                        MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; onClicked: board.pick(cell.one.date); onDoubleClicked: board.open(cell.one.date); onWheel: event => board.move(event.angleDelta.y > 0 ? -7 : 7) }
                    }
                }
                // what stands on the day that is chosen, and the line to write on it
                Rectangle {
                    id: plan
                    readonly property bool on: board.typing === "day"
                    readonly property var there: board.on(board.day).filter(task => !task.done)
                    y: 422; width: parent.width; height: 46
                    color: on ? "#ffffff" : "transparent"
                    border { width: on ? 3 : 2; color: root.ink }
                    MouseArea { anchors.fill: parent; enabled: !plan.on; cursorShape: Qt.IBeamCursor; onClicked: board.open(board.day) }
                    Rectangle { width: dated.implicitWidth + 28; height: parent.height; color: root.ink; Mono { id: dated; t: root.t; anchors.centerIn: parent; text: plan.on ? board.meaning : Settings.date(board.day, "ddd d MMM").toLowerCase(); color: "#f1f4e4"; font { pixelSize: 19; bold: true } } }
                    Field { ink: root.ink; x: dated.implicitWidth + 42; width: parent.width - x - 14; height: parent.height; what: "day" }
                    Ink { visible: !plan.on; x: dated.implicitWidth + 42; width: parent.width - x - 14; height: parent.height; text: plan.there.map(task => (task.time ? Settings.time(task.when) + " " : "") + task.what).join(", ") || (board.part === "d" ? "free, enter writes on it" : "nothing planned") }
                }
            }

            // the focus
            Item {
                x: 100; y: 920; width: 640
                Cap { id: fcap; ink: root.ink; size: 20; text: "f"; on: board.part === "f"; onClicked: board.goTo("f") }
                Ink { x: fcap.width + 14; width: parent.width - x; height: 31; text: (Pomodoro.running ? "focus until " + Settings.time(new Date(Date.now() + Pomodoro.left * 1000)) : Pomodoro.begun ? "focus waits" : "focus") + (root.main ? " · " + root.main.what : "") }
                Anton { id: left; t: root.t; y: 48; text: Pomodoro.time; color: root.ink; font.pixelSize: 128 }
                Steps { t: root.t; light: true; x: left.width + 32; y: 56; width: parent.width - x; height: 42; value: Pomodoro.begun ? 1 - Pomodoro.left / Pomodoro.total : 0 }
                Row {
                    x: left.width + 32; y: 122
                    spacing: 12
                    Cap { ink: root.ink; size: 28; on: true; text: Pomodoro.running ? "pause" : Pomodoro.begun ? "go on" : "start"; onClicked: !Pomodoro.begun && root.main ? Pomodoro.on(root.main) : Pomodoro.toggle() }
                    Cap { visible: Pomodoro.begun; ink: root.ink; size: 28; text: Pomodoro.task ? "finish" : "reset"; onClicked: Pomodoro.task ? Pomodoro.finish() : Pomodoro.reset() }
                }
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 1160
                spacing: 12
                Cap { ink: root.ink; text: "?"; onClicked: board.help = true }
                Ink { height: 28; text: "all keys"; font { pixelSize: 18; bold: false } }
                Item { width: 14; height: 1 }
                Cap { ink: root.ink; text: "esc"; onClicked: root.leave() }
                Ink { height: 28; text: "close"; font { pixelSize: 18; bold: false } }
            }
        }

        // ---- the switches: the small circles in the corners of the card. A lit one is on.
        Repeater {
            model: 8
            Item {
                id: sw
                required property int index
                readonly property var one: board.switches[index]
                readonly property int side: index & 2 ? 1 : -1             // 1 2 | 3 4 above, 5 6 | 7 8 below
                readonly property real off: (index & 1) === (side > 0 ? 1 : 0) ? root.far : root.far - 112
                x: card.middle + side * off - 56
                y: card.centre + (index < 4 ? (root.tall ? -540 : -612) : (root.tall ? 470 : 520)) - 44
                width: 112; height: 150
                opacity: one.here ? 1 : 0.45
                Rectangle { anchors.fill: said; anchors { topMargin: -2; bottomMargin: -2 } color: root.c.bg }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 88; height: 88; radius: 44
                    antialiasing: true
                    color: sw.one.on ? root.t.dark.acc : hit.containsMouse ? root.c.tile : root.c.bg
                    border { width: 6; color: root.c.fg }
                    Anton { t: root.t; anchors.centerIn: parent; text: sw.index + 1; color: sw.one.on ? root.ink : root.c.fg; font.pixelSize: 44 }
                }
                Column {
                    id: said
                    y: 94
                    width: parent.width
                    Mono { t: root.t; width: parent.width; height: 24; horizontalAlignment: Text.AlignHCenter; text: sw.one.label; color: root.c.fg; font { pixelSize: 15; bold: true } }
                    Mono { t: root.t; width: parent.width; height: 20; horizontalAlignment: Text.AlignHCenter; text: sw.one.detail.replace("mullvad · ", ""); color: root.c.muted; font.pixelSize: 14 }
                }
                MouseArea { id: hit; anchors.fill: parent; enabled: sw.one.here; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? sw.one.more() : sw.one.press() }
            }
        }

        Item {
            id: left2
            Component.onCompleted: if (Look.motion !== "none") come.start()
            ParallelAnimation {
                id: come
                NumberAnimation { target: left2; property: "x"; from: -200; to: 0; duration: 120; easing.type: Easing.OutQuad }
                NumberAnimation { target: right; property: "x"; from: 200; to: 0; duration: 120; easing.type: Easing.OutQuad }
            }
            // ---- outside
            Block {
                readonly property var now: Weather.now
                readonly property var sun: now ? [["sunrise", now.daily.sunrise[0]], ["sunset", now.daily.sunset[0]], ["sunrise", now.daily.sunrise[1]]].find(s => new Date(s[1]) > board.now) : null
                id: sky
                x: root.at.left; y: root.at.top; height: 354
                z: 1        // the towns lie over what is under them
                head: "outside"
                Town {
                    id: town
                    x: open ? 0 : 520 - width
                    z: 2
                    t: Object.assign({}, root.t, { dark: root.c })
                    size: 18
                    width: open ? 520 : Math.min(340, named.advanceWidth + 4)
                    TextMetrics { id: named; font { family: root.t.fonts.mono; pixelSize: 18 } text: Weather.town || "set a town" }
                }
                Anton { t: root.t; y: 34; width: 520; height: 108; verticalAlignment: Text.AlignVCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 54; text: sky.now ? Weather.name(sky.now.current.weather_code) + "  " + Math.round(sky.now.current.temperature_2m) + "°" : Weather.place ? "no word yet" : "and outside?"; color: root.c.fg; font.pixelSize: 82 }
                Said { y: 144; width: 520; text: sky.sun ? `${sky.sun[0]} ${Settings.time(new Date(sky.sun[1]))} · in ${root.until(new Date(sky.sun[1]))} · wind ${Math.round(sky.now.current.wind_speed_10m)} km/h` : Weather.place ? "it tries again soon" : "name a town above" }
                // The next twelve hours, a castellation of the card again: a wet hour fills from below.
                Row {
                    y: 188
                    Repeater {
                        model: Weather.rain.length
                        Rectangle {
                            id: then
                            required property int index
                            readonly property var one: Weather.rain[index] ?? ({ at: "", rain: 0 })
                            readonly property bool wet: one.rain >= 0.1
                            width: 520 / 12; height: 66
                            color: index % 2 ? root.c.cast : root.c.castOdd
                            Rectangle { visible: then.wet; anchors.bottom: parent.bottom; width: parent.width; height: Math.min(66, 14 + 14 * then.one.rain); color: root.c.accText }
                            Mono { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; y: 4; height: 24; text: then.one.at; color: then.wet && then.one.rain > 1.8 ? root.c.bg : root.c.fg; font.pixelSize: 17 }
                        }
                    }
                }
                Said { visible: Weather.rain.length > 0; y: 256; height: 32; width: 520; text: Weather.rainWords || "no rain in sight"; color: Weather.rainWords ? root.c.accText : root.c.fg }
                Small { y: 290; width: 520; height: 30; text: Weather.days.slice(0, 3).map(day => day.at + " " + day.warm + " " + Weather.name(day.code)).join(" · ") }
            }

            // ---- to do
            Block {
                id: todo
                x: root.at.left; y: root.tall ? root.at.low : root.at.top + 370; height: root.tall ? 440 : 452
                key: "t"; head: "to do"
                note: (Todo.tasks.length ? Todo.tasks.length + " open" : "all done") + (list.below > 0 ? ` · ${list.below} more below` : "")
                Item {
                    id: fresh
                    readonly property bool on: board.typing === "new"
                    y: 36; width: 520; height: 42
                    Mono { t: root.t; height: 40; text: "+"; color: root.c.accText; font { pixelSize: 24; bold: true } }
                    Small { visible: !fresh.on || !board.draft; x: 36; height: 40; text: fresh.on ? "fri 18:00 call home" : "a new one, like: tomorrow 9:30 dentist" }
                    MouseArea { anchors.fill: parent; enabled: !fresh.on; cursorShape: Qt.IBeamCursor; onClicked: board.write() }
                    Field { x: 36; width: told.x - x - 12; height: 40; what: "new" }
                    Rectangle { id: told; visible: fresh.on && !!board.draft; anchors.right: parent.right; y: 6; width: visible ? read.implicitWidth + 18 : 0; height: 28; color: root.t.dark.acc; Mono { id: read; t: root.t; anchors.centerIn: parent; text: board.meaning || "enter adds it"; color: root.ink; font { pixelSize: 17; bold: true } } }
                    Rectangle { y: 39; width: 520; height: 3; color: fresh.on ? root.c.accText : root.c.lifted }
                }
                Said { visible: !board.tasks.length; y: 88; text: "nothing left to do" }
                ListView {
                    id: list
                    readonly property int below: board.tasks.length - Math.round((contentY + height) / 41)
                    readonly property int at: board.part === "t" ? board.at : -1
                    x: -16; y: 86; width: 552; height: Math.floor((todo.height - 32 - y) / 41) * 41
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: board.tasks.length          // a number: the list stays where it is when one changes
                    onAtChanged: if (at >= 0) positionViewAtIndex(at, ListView.Contain)
                    delegate: Item {
                        id: line
                        required property int index
                        width: 552; height: 41
                        Item {
                            id: job
                            readonly property var task: board.tasks[line.index] ?? null
                            readonly property bool done: task?.done ?? false
                            readonly property bool edits: board.typing === "edit" && board.edited === task
                            x: 16; width: 520; height: 41
                            HoverHandler { id: over }
                            Mine { visible: !!job.task && board.task === job.task && !fresh.on }
                            Rectangle {
                                y: 10; width: 21; height: 21
                                color: job.done ? root.c.fg : job.task === Todo.next ? root.t.dark.acc : "transparent"
                                border { width: 3; color: root.c.fg }
                                Rectangle { visible: box.containsMouse; anchors { fill: parent; margins: 6 } color: job.done ? root.c.bg : root.c.fg }
                                MouseArea { id: box; anchors { fill: parent; margins: -9 } hoverEnabled: true; onClicked: job.done ? Todo.untick(job.task) : Todo.tick(job.task) }
                            }
                            Mono {
                                t: root.t
                                visible: !job.edits
                                x: 36; width: when.x - x - 14; height: 41
                                text: job.task?.what ?? ""
                                color: job.done ? root.c.muted : root.c.fg
                                font { pixelSize: 20; bold: true; strikeout: job.done; underline: words.containsMouse }
                                MouseArea { id: words; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.IBeamCursor; onClicked: board.edit(job.task) }
                            }
                            Loader { active: job.edits; x: 36; width: when.x - x - 20; height: 41; sourceComponent: Field { what: "edit" } }
                            Small { id: when; x: 490 - implicitWidth; height: 41; text: job.edits ? board.meaning || "enter keeps it" : job.done ? "done" : (Todo.late(job.task) ? "late · " : "") + board.when(job.task); color: job.edits || !job.done && (job.task === Todo.next || Todo.late(job.task)) ? root.c.accText : root.c.muted }
                            Cross { visible: over.hovered && !job.edits; anchors.right: parent.right; onPressed: Todo.remove(job.task) }
                        }
                    }
                }
            }

            // ---- the note
            Block {
                id: leafs
                x: root.at.left; y: root.tall ? root.at.top + 370 : root.at.top + 838; height: root.tall ? 330 : 284
                key: "n"; head: "note"
                note: Memo.trouble || (board.typing === "note" ? "kept" : "")
                Hatch { visible: !Memo.text && board.typing !== "note"; y: 40; width: 520; height: leafs.height - 72; ink: root.c.line }
                Rectangle { visible: !Memo.text && board.typing !== "note"; x: 90; y: leafs.height / 2 - 18; width: 340; height: 38; color: root.c.bg; Said { anchors.centerIn: parent; text: "nothing written yet" } }
                MouseArea { y: 36; width: 520; height: parent.height - y; enabled: board.typing !== "note"; cursorShape: Qt.IBeamCursor; onClicked: board.note() }
                Flickable {
                    id: leaf
                    y: 40; width: 520; height: leafs.height - 72
                    clip: true
                    interactive: contentHeight > height
                    contentHeight: Math.max(height, note.implicitHeight)
                    boundsBehavior: Flickable.StopAtBounds
                    BoardText {
                        id: note
                        board: root.desk
                        width: 520; height: leaf.contentHeight
                        color: root.c.fg; selectionColor: root.t.dark.acc; selectedTextColor: root.ink
                        font { family: root.t.fonts.mono; pixelSize: 20 }
                        onCursorRectangleChanged: if (writes) leaf.contentY = Math.max(0, Math.min(cursorRectangle.y, Math.max(leaf.contentY, cursorRectangle.y + cursorRectangle.height - leaf.height)))
                        cursorDelegate: Rectangle { visible: note.writes; width: 11; color: root.t.dark.acc; opacity: 0.8 }
                    }
                }
            }

            // ---- the last pictures
            Block {
                x: root.at.left; y: root.tall ? root.at.low + 456 : root.at.top + 1138; height: root.tall ? 180 : 194
                key: "s"; head: "screenshots"
                note: Shots.said || (board.shot ? "enter copy · e draw · o open" : board.shots.length ? "" : "none yet")
                Repeater {
                    model: Math.min(3, board.shots.length)
                    Item {
                        id: photo
                        required property int index
                        readonly property int first: board.part === "s" ? Math.max(0, Math.min(board.shots.length - 3, board.at - 1)) : 0
                        readonly property var one: board.shots[first + index] ?? null
                        readonly property bool mine: !!one && board.shot === one
                        x: index * 177; y: 36; width: 166; height: 122
                        Image { width: 166; height: 92; source: photo.one?.url ?? ""; sourceSize.width: 360; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
                        Rectangle { width: 166; height: 92; color: "transparent"; border { width: photo.mine ? 5 : 2; color: photo.mine ? root.c.accText : root.c.lifted } }
                        Small { y: 93; width: 166; height: 24; text: photo.one?.when ?? ""; color: photo.mine ? root.c.fg : root.c.muted; font.pixelSize: 16 }
                        MouseArea { anchors.fill: parent; onClicked: { board.goTo("s"); board.at = photo.first + photo.index } onDoubleClicked: board.run() }
                    }
                }
            }
        }

        Item {
            id: right
            // ---- what plays
            Block {
                id: song
                readonly property var player: Media.player
                x: root.at.right; y: root.at.top; height: 392
                head: player ? Media.playing ? "playing" : "paused" : "sound"
                note: Mpris.players.values.length > 1 ? Notifs.clean(player?.identity ?? "", 18).toLowerCase() + " ›" : ""
                opens: Mpris.players.values.length > 1
                onClicked: { const all = Mpris.players.values; Media.chosen = all[(all.indexOf(player) + 1) % all.length].dbusName }      // the next one that can play
                Rectangle {
                    y: 38; width: 196; height: 196
                    color: root.c.ghost
                    border { width: 3; color: root.c.slab }
                    Image { id: sleeve; anchors { fill: parent; margins: 3 } source: Media.cover; sourceSize: Qt.size(400, 400); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                    // no picture: the circle of the card
                    Repeater {
                        model: sleeve.status === Image.Ready ? [] : [[164, root.c.slab], [146, root.c.bg], [92, root.c.lifted], [30, root.c.bg]]
                        Rectangle { required property var modelData; anchors.centerIn: parent; width: modelData[0]; height: width; radius: width / 2; antialiasing: true; color: modelData[1] }
                    }
                }
                Anton { t: root.t; x: 216; y: 38; width: 304; height: 92; verticalAlignment: Text.AlignVCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 26; text: song.player ? Media.title : "silence"; color: root.c.fg; font.pixelSize: 60 }
                Said { x: 216; y: 134; width: 304; height: 32; text: song.player ? Media.artist || "unknown artist" : "nothing is playing" }
                Small { x: 216; y: 166; width: 304; text: song.player ? Media.album : "play something, it shows here"; font.pixelSize: 17 }
                Row {
                    visible: !!song.player
                    x: 216; y: 202
                    spacing: -2
                    Cap { size: 20; text: "back"; opacity: Media.canPrevious ? 1 : 0.45; onClicked: Media.previous() }
                    Cap { size: 20; text: Media.playing ? "pause" : "play"; on: Media.playing; onClicked: Media.toggle() }
                    Cap { size: 20; text: "next"; opacity: Media.canNext ? 1 : 0.45; onClicked: Media.next() }
                }
                Fader {
                    t: root.t
                    visible: !!song.player
                    y: 252; width: 520; height: 20
                    fixed: !song.player?.canSeek || !song.player?.lengthSupported
                    value: song.player?.lengthSupported && song.player.length > 0 ? Math.min(1, song.player.position / song.player.length) : 0
                    onMoved: v => song.player.position = v * song.player.length
                }
                Said { visible: !!song.player; y: 274; height: 32; text: Media.time.replace(/\b0(\d:)/g, "$1") }
                // the words, as captions; without them the last five seconds out of the speaker
                Key { visible: Lyrics.here; t: root.t; y: 320; ink: root.c.fg; size: 16; text: "cc" }
                Mono { t: root.t; visible: Lyrics.here; x: 50; y: 316; width: 470; height: 34; text: Lyrics.line || "[music]"; color: Lyrics.line ? root.c.fg : root.c.muted; font { pixelSize: 21; bold: true } }
                Row {
                    id: wave
                    visible: !Lyrics.here
                    y: 312; height: 48
                    spacing: 520 / 64 - 5
                    Repeater {
                        model: root.full && wave.visible ? 64 : 0
                        Rectangle { required property int index; anchors.bottom: parent.bottom; width: 5; height: 3 + 45 * Math.sqrt(Media.playing ? Media.wave[index] : 0); color: root.c.fg }
                    }
                }
            }

            // ---- how loud each one is
            Block {
                x: root.at.right; y: root.at.top + 408; height: 234
                key: "v"; head: "loudness"
                note: Audio.speaker ? Audio.name(Audio.speaker).toLowerCase() + (opens ? " ›" : "") : "no speaker"
                opens: Audio.speakers.length > 1
                onClicked: board.output()
                Repeater {
                    model: Math.min(4, board.voices.length)
                    Item {
                        id: voice
                        required property int index
                        readonly property int nth: (board.part === "v" ? 4 * Math.floor(board.at / 4) : 0) + index
                        readonly property var one: board.voices[nth] ?? null
                        function mine() { board.goTo("v"); board.at = nth }
                        visible: !!one?.node
                        y: 38 + 41 * index; width: 520; height: 41
                        Mine { visible: board.part === "v" && board.at === voice.nth }
                        Said { width: 170; height: 41; text: (voice.one?.name ?? "").toLowerCase(); font.underline: mute.containsMouse; MouseArea { id: mute; anchors.fill: parent; hoverEnabled: true; onClicked: board.mute(voice.one) } }
                        Fader { t: root.t; x: 184; y: 9; width: 250; value: voice.one?.volume ?? 0; dim: voice.one?.muted ?? false; onMoved: value => { voice.mine(); board.loud(voice.one, value) } }
                        Said { anchors.right: parent.right; height: 41; text: voice.one?.muted ? "muted" : Math.round(100 * (voice.one?.volume ?? 0)) + "%"; color: voice.one?.muted ? root.c.muted : root.c.fg }
                    }
                }
            }

            // ---- the machine, with the last two minutes behind each number, and who works in it
            Block {
                x: root.at.right; y: root.tall ? root.at.low : root.at.top + 658; height: root.tall ? 636 : 674
                key: "p"; head: "machine"
                note: "on for " + (root.minutes >= 1440 ? Math.floor(root.minutes / 1440) + " d " : "") + (root.minutes >= 60 ? Math.floor(root.minutes / 60) % 24 + " h " : "") + root.minutes % 60 + " min"
                Repeater {
                    id: machine
                    readonly property var rows: [
                        { name: "cpu", text: isNaN(Stats.cpu) ? "–" : Math.round(Stats.cpu) + "%", note: isNaN(Stats.cpuHeat) ? "" : Math.round(Stats.cpuHeat) + "°", past: Stats.past.cpu },
                        { name: "gpu", text: isNaN(Stats.gpu) ? "–" : Math.round(Stats.gpu) + "%", note: isNaN(Stats.gpuHeat) ? "" : Math.round(Stats.gpuHeat) + "°", past: Stats.past.gpu },
                        { name: "memory", text: Stats.memory.toFixed(1), note: "/ " + Math.round(Stats.memoryAll), past: Stats.past.memory }]
                    model: 3          // a number: a meter stays while its words change
                    Item {
                        id: meter
                        required property int index
                        readonly property var one: machine.rows[index]
                        x: index * 180; y: 38; width: 160; height: 128
                        Small { text: meter.one.name }
                        Small { anchors.right: parent.right; text: meter.one.note }
                        Anton { t: root.t; y: 28; height: 44; verticalAlignment: Text.AlignVCenter; text: meter.one.text; color: root.c.fg; font.pixelSize: 44 }
                        Rectangle { y: 80; width: 160; height: 48; color: root.c.ghost }
                        Row {
                            y: 80; height: 48
                            spacing: 1
                            Repeater {
                                model: root.full ? 40 : 0
                                Rectangle {
                                    required property int index
                                    anchors.bottom: parent.bottom
                                    width: 3; height: 2 + 0.46 * Math.min(100, meter.one.past?.[index + 20] ?? 0)
                                    color: index === 39 ? root.c.accText : root.c.fg
                                }
                            }
                        }
                    }
                }
                Small { visible: !board.programs.length; y: 184; text: "counting who works" }
                Repeater {
                    model: board.programs.length
                    Item {
                        id: work
                        required property int index
                        readonly property var one: board.programs[index] ?? null
                        readonly property real load: one?.cpu ?? 0
                        visible: !!one
                        y: 180 + 46 * index; width: 520; height: 46
                        HoverHandler { id: on }
                        Mine { visible: board.part === "p" && board.at === work.index }
                        MouseArea { anchors.fill: parent; onClicked: { board.goTo("p"); board.at = work.index } onDoubleClicked: board.run() }
                        Emblem { y: 6; width: 34; height: 34; t: root.t; app: work.one ?? ({ name: " ", emblem: "", icon: "" }) }
                        Said { x: 48; width: 132; height: 46; text: (work.one?.name ?? "").toLowerCase(); font.underline: on.hovered }
                        Steps { t: root.t; light: Look.light; x: 190; y: 14; width: 130; height: 18; value: Math.min(1, work.load / 100) }
                        Said { x: 322; width: 66; height: 46; horizontalAlignment: Text.AlignRight; text: Math.round(work.load) + "%"; color: work.load > 80 ? root.c.accText : root.c.fg }
                        Small { x: 396; width: 86; height: 46; horizontalAlignment: Text.AlignRight; text: (work.one?.memory ?? 0).toFixed(1) + " gb" }
                        Cross { anchors.right: parent.right; height: 46; onPressed: { board.goTo("p"); board.at = work.index; Busiest.ask(work.one) } }
                    }
                }
                // the disks: a click opens one
                Repeater {
                    model: Math.min(root.tall ? 2 : 3, Stats.disks.length)
                    Item {
                        id: disk
                        required property int index
                        readonly property var one: Stats.disks[index] ?? Stats.disks[0]
                        y: 426 + 40 * index; width: 520; height: 40
                        Said { width: 180; height: 40; text: disk.one.path === "/" ? "system" : disk.one.name.toLowerCase(); font.underline: opens.containsMouse }
                        Steps { t: root.t; light: Look.light; x: 190; y: 11; width: 130; height: 18; value: disk.one.used / disk.one.all }
                        Small { anchors.right: parent.right; height: 40; text: Math.round(disk.one.all - disk.one.used) + " gb free" }
                        MouseArea { id: opens; anchors.fill: parent; hoverEnabled: true; onClicked: { root.leave(); Quickshell.execDetached(["xdg-open", disk.one.path]) } }
                    }
                }
                Item {
                    y: parent.height - 78; width: 520; height: 78
                    Rectangle { width: 520; height: 2; color: root.c.line }
                    Small { y: 8; text: Net.online ? "net ↓ " + Net.rate + " mb/s" : "no net" }
                    Small { y: 8; anchors.right: parent.right; text: Windows.all.length === 1 ? "1 window" : Windows.all.length + " windows" }
                    Cap { id: ucap; y: 46; text: "u"; on: board.part === "u"; onClicked: board.goTo("u") }
                    Said { x: ucap.width + 12; y: 41; width: (install.visible ? install.x - 12 : 520) - x; text: Updates.busy ? "looking for updates" : Updates.state === "failed" ? "updates: no answer" : Updates.state !== "known" ? "updates: not known" : !Updates.list.length ? "up to date" : Updates.list.length + (Updates.list.length === 1 ? " update" : " updates") + (Updates.restart ? ", then a restart" : "") }
                    Cap { id: install; visible: Updates.list.length > 0; anchors.right: parent.right; y: 43; size: 20; text: "install"; onClicked: { board.goTo("u"); Updates.install() } }
                }
            }
        }

        // ---- over it all: the question, or the keys, on a strip across the card
        Rectangle { visible: board.help || !!board.question; anchors.fill: parent; color: Qt.alpha(root.c.bg, 0.72); MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: board.question ? board.answer(false) : board.help = false } }
        Rectangle {
            id: slip
            readonly property var q: board.question
            visible: board.help || !!q
            anchors.centerIn: parent
            width: q ? 860 : 980; height: q ? 262 : 560
            color: root.t.dark.slab
            border { width: 8; color: root.ink }
            MouseArea { anchors.fill: parent; onClicked: if (!slip.q) board.help = false }
            Row { x: 8; y: 8; Repeater { model: 8; Rectangle { required property int index; width: (slip.width - 16) / 8; height: 16; color: root.t.wedge.dark[7 - index] } } }
            Anton { t: root.t; x: 48; y: 52; width: parent.width - 96; text: slip.q ? slip.q.title : "every key"; color: root.ink; font.pixelSize: 48 }
            Ink { visible: !!slip.q; x: 48; y: 116; width: parent.width - 96; text: slip.q?.line ?? ""; font.bold: false }
            Row {
                x: 48; y: 178
                spacing: 14
                Repeater {
                    model: slip.q ? [slip.q.no, slip.q.yes] : []
                    Key {
                        id: answer
                        required property string modelData
                        required property int index
                        t: root.t; ink: root.ink; size: 24; button: true
                        on: board.sure === (index === 1); text: modelData
                        HoverHandler { onHoveredChanged: if (hovered) board.sure = answer.index === 1 }
                        onClicked: board.answer(index === 1)
                    }
                }
            }
            Repeater {
                model: slip.q ? [] : board.keys
                Row {
                    id: tip
                    required property var modelData
                    required property int index
                    x: 48 + 460 * (index >> 3); y: 132 + 50 * (index & 7)
                    spacing: 14
                    Key { t: root.t; ink: root.ink; size: 20; text: tip.modelData[0] }
                    Ink { height: 31; text: tip.modelData[1]; font.bold: false }
                }
            }
        }
    }
}
