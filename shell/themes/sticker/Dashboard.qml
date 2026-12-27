import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.core
import qs.services
import "words.js" as Words

// The day. The sheet comes back over the screen and everything is printed on it: the time and the weather, the list and the month,
// the song and the machine. What can be moved is stuck on: the note, the photos, and the eight switches, which are stickers you
// peel off. She looks out from behind its edge. Super+Shift+X or a click on the time; Esc or a click closes it.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property bool light: Look.light
    readonly property var c: light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: Math.min(screen.height / 1440, screen.width / 2000)      // as the bar
    readonly property real wide: screen.width / unit
    readonly property real high: screen.height / unit
    property real openedAt: Date.now()
    function leave() { if (Busy.sheet === "dashboard") Busy.sheet = "" }      // not the one that comes after it
    readonly property var desk: board          // inside a component `board: board` would mean itself
    // What the focus is for, else what comes next.
    readonly property var main: Pomodoro.task ?? (Pomodoro.begun ? null : Todo.next ?? Todo.tasks[0] ?? null)

    screen: bar.screen
    color: c.sheet
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-dashboard"
    margins.top: Math.round(40 * unit)
    HyprlandFocusGrab { active: true; windows: [root, root.bar]; onCleared: root.leave() }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "dashboard" } }

    FileView { id: uptime; path: "/proc/uptime"; blockLoading: true; printErrors: false }
    Connections { target: board; function onNowChanged() { uptime.reload() } }

    Rectangle { anchors.fill: parent; color: root.c.under }
    FocusScope {
        y: -root.margins.top
        width: root.wide; height: root.high
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => board.key(event)
        Board { id: board; onLeave: root.leave() }
        readonly property string picture: Look.picture("sticker")
        // An upright screen has her under the print, as on its desktop, and is measured by its width as there.
        Item {
            id: ground
            readonly property bool upright: root.screen.height > root.screen.width
            readonly property real more: upright ? root.wide / 1440 : 1
            readonly property bool cut: parent.picture.endsWith("/figure.png")
            width: parent.width / more; height: parent.height / more
            scale: more
            transformOrigin: Item.TopLeft
            Image {
                x: ground.upright ? ground.cut ? 5 : 0 : parent.width - (ground.cut ? 630 : 640)
                y: ground.upright ? ground.cut ? 1160 : 1000 : ground.cut ? 60 : 0
                width: ground.upright ? 1430 + (ground.cut ? 0 : 10) : ground.cut ? 1240 : 640
                height: ground.cut ? width * 1.3637 : parent.height - y
                source: ground.parent.picture
                sourceSize: ground.cut ? Qt.size(width * Math.min(1, root.unit * ground.more), 0) : Qt.size(0, height * root.unit * ground.more)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
            Loader { active: !ground.parent.picture; y: ground.upright ? -240 : 0; sourceComponent: Own { t: root.t; upright: ground.upright } }
            Sheet {
                anchors.fill: parent; c: root.c; upright: ground.upright
                pose: upright ? [1300, 1160, 330, 430, 74] : [parent.width - 230, parent.width - 450, 300, 240, 74]
                pulled: 1
                // It comes from the place it has on the desktop.
                NumberAnimation on pulled { running: Look.motion === "full"; from: ground.upright ? 0.8 : 1.25; to: 1; duration: 220; easing.type: Easing.OutCubic }
            }
        }
        MouseArea { anchors.fill: parent; onClicked: board.typing ? board.stop() : root.leave() }

        // ---- pieces
        component Word: Txt { t: root.t; color: root.c.print }
        component Strong: Word { font.weight: Font.ExtraBold }
        component Huge: Big { t: root.t; color: root.c.print }
        // A key: printed full, and yellow while its part has the keys.
        component Cap: Rectangle {
            id: cap
            property string part
            property string key: part
            property color ink: root.c.print
            property color ground: root.c.sheet
            property var act: () => part === "t" ? board.write() : part === "n" ? board.note() : board.goTo(part)
            readonly property bool lit: !!part && board.part === part || at.containsMouse
            width: Math.max(32, letter.implicitWidth + 16); height: 32
            color: lit ? root.c.mark : ink
            Strong { id: letter; anchors.centerIn: parent; text: cap.key; color: cap.lit ? root.c.onMark : cap.ground; font.pixelSize: 20 }
            MouseArea { id: at; anchors { fill: parent; margins: -6 } hoverEnabled: true; onClicked: cap.act() }
        }
        // The head of a part: its key, a large word and a thick line, or for a small part neither.
        component Head: Item {
            id: head
            property alias part: cap.part
            property alias text: title.text
            property alias note: much.text
            property real room: 0            // for what stands at its right
            property bool small: false
            property bool link: false
            signal pressed
            width: parent?.width ?? 0
            height: small ? 38 : 64
            Cap { id: cap; visible: part; y: head.small ? 0 : 4 }
            Huge { id: title; x: cap.visible ? 46 : 0; y: head.small ? -1 : -4; height: head.small ? 34 : 46; width: Math.min(implicitWidth, parent.width - x - head.room - (much.text ? much.width + 16 : 0)); verticalAlignment: Text.AlignVCenter; font.pixelSize: head.small ? 24 : 36 }
            Word { id: much; anchors { right: parent.right; rightMargin: head.room } y: head.small ? 0 : 6; height: 34; width: Math.min(implicitWidth, parent.width * 0.55); verticalAlignment: Text.AlignVCenter; font { pixelSize: 21; weight: Font.ExtraBold; underline: over.containsMouse }
                MouseArea { id: over; anchors.fill: parent; enabled: head.link; hoverEnabled: enabled; onClicked: head.pressed() } }
            Rectangle { visible: !head.small; y: 58; width: parent.width; height: 6; color: root.c.print }
        }
        component Knob: MouseArea {
            property alias name: sign.name
            property alias size: sign.size
            property alias color: sign.color
            width: size + 14; height: size + 14
            opacity: enabled ? 1 : 0.45
            hoverEnabled: true
            Rectangle { visible: parent.containsMouse; anchors.fill: parent; color: root.c.rail }
            Sign { id: sign; anchors.centerIn: parent; size: 32; weight: 3.2; color: root.c.print }
        }
        component Field: BoardField {
            id: field
            board: root.desk
            height: 44
            verticalAlignment: TextInput.AlignVCenter
            color: root.c.print; selectionColor: root.c.mark; selectedTextColor: root.c.onMark
            font { family: root.t.fonts.text; pixelSize: 25; weight: Font.DemiBold }
            cursorDelegate: Rectangle { visible: field.activeFocus; width: 5; color: field.color }
        }
        // How the words of a field were read.
        component Told: Rectangle {
            property alias text: told.text
            visible: text
            width: told.implicitWidth + 20; height: 32
            color: root.c.mark
            Strong { id: told; anchors.centerIn: parent; color: root.c.onMark; font.pixelSize: 19 }
        }
        component Print: Item { MouseArea { anchors.fill: parent; onClicked: board.stop() } }      // a click on it is not one beside it
        // Something of paper that lies on the sheet, a little turned.
        component Paper: Item {
            property alias color: sheet2.color
            RectangularShadow { anchors.fill: parent; offset.y: 6; blur: 12; color: "#8814183a" }
            Rectangle { id: sheet2; anchors.fill: parent; color: root.c.paper }
        }

        Item {
            id: all
            width: 2560; height: 1440
            scale: Math.min(1, root.wide / (ground.upright ? 2200 : 2560))       // a screen that is less wide gets all of it smaller
            transformOrigin: Item.TopLeft

            // ==================== the time, the sky, the focus
            Digits { t: root.t; x: 40; y: 70; high: 290; time: Settings.time(board.now).split(" ")[0]; half: Settings.half(board.now); ink: root.c.paper }
            Print {
                id: sky
                readonly property var now: Weather.now
                x: 52; y: 664; width: 556; height: 290; z: town.open ? 1 : 0
                Head { text: Settings.date(board.now, "dddd d MMM").toLowerCase(); note: "week " + board.week }
                Sign { visible: !!sky.now; y: 86; size: 62; weight: 2.8; name: sky.now ? Words.sky(sky.now.current.weather_code, !sky.now.current.is_day) : ""; color: root.c.print }
                Huge { visible: !!sky.now; x: 78; y: 76; width: 150; height: 80; verticalAlignment: Text.AlignVCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 30; tight: 0.06; font.pixelSize: 72; text: sky.now ? Math.round(sky.now.current.temperature_2m) + "°" : "" }
                Strong { id: named; visible: !town.open; x: sky.now ? 240 : 0; y: 82; width: Math.min(implicitWidth, 556 - x); height: 32; font { pixelSize: 23; underline: over2.containsMouse } text: Weather.town.toLowerCase() || "set a town"; MouseArea { id: over2; anchors { fill: parent; margins: -4 } hoverEnabled: true; onClicked: town.open = true } }
                Word { x: named.x; y: 116; width: 556 - x; font.pixelSize: 22; text: sky.now ? Weather.name(sky.now.current.weather_code) + (Weather.feels ? ", like " + Weather.feels : "") : Weather.place ? "no word of the weather yet" : "and the weather is printed here" }
                // Twelve hours of rain, as the bars of a code: a tall one is a wet hour.
                Repeater {
                    model: Weather.rain.length
                    Item {
                        id: hour
                        required property int index
                        readonly property var one: Weather.rain[index] ?? ({ at: "", rain: 0 })
                        readonly property bool wet: one.rain >= 0.1
                        x: index * 26; y: 172; width: 24; height: 76
                        Rectangle { anchors { bottom: parent.bottom; bottomMargin: 24 } width: 20; height: hour.wet ? Math.min(52, 16 + 14 * hour.one.rain) : 6; color: hour.wet ? root.c.mark : root.c.rail }
                        Word { visible: hour.index % 3 === 0; y: 54; elide: Text.ElideNone; font.pixelSize: 18; text: hour.one.at }
                    }
                }
                Word { visible: Weather.rain.length > 0; y: 256; width: 312; font.pixelSize: 21; text: Weather.rainWords || "no rain in sight" }
                Repeater {
                    model: Math.min(3, Weather.days.length)
                    Item {
                        id: then
                        required property int index
                        readonly property var one: Weather.days[index] ?? Weather.days[0]
                        x: 336; y: 168 + index * 40; width: 220; height: 40
                        Strong { height: 40; verticalAlignment: Text.AlignVCenter; text: Settings.date(then.one.date, "ddd").toLowerCase(); font.pixelSize: 22 }
                        Sign { x: 62; y: 5; size: 30; weight: 2.8; name: Words.sky(then.one.code); color: root.c.print }
                        Strong { x: 100; width: 58; height: 40; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter; text: then.one.warm; font.pixelSize: 22 }
                        Word { anchors.right: parent.right; height: 40; verticalAlignment: Text.AlignVCenter; text: then.one.cold ?? ""; font.pixelSize: 20 }
                    }
                }
                Town { id: town; t: root.t; y: 74; visible: open; width: 500; size: 26; radius: 0; ink: root.c.fg; accent: root.c.accText; ground: root.c.card; faint: root.c.muted }
            }
            Print {
                x: 52; y: 980; width: 556; height: 210
                Head { part: "f"; text: Pomodoro.task || !Pomodoro.begun ? "focus" : Pomodoro.name.toLowerCase() }
                Slap { t: root.t; name: "timer"; x: -6; y: 74; width: 128; rotation: Pomodoro.running ? -8 : 0 }
                Huge { x: 138; y: 70; height: 62; verticalAlignment: Text.AlignVCenter; elide: Text.ElideNone; font.pixelSize: 56; color: Pomodoro.running ? root.c.mark : root.c.print; text: Pomodoro.time }
                Word { x: 140; y: 132; width: 416; font.pixelSize: 23; text: root.main?.what ?? (Pomodoro.begun ? Pomodoro.about : "for nothing yet") }
                Row {
                    x: 400; y: 78
                    spacing: 4
                    layoutDirection: Qt.RightToLeft
                    width: 156
                    Knob { size: 38; name: Pomodoro.running ? "pause" : "play"; onClicked: !Pomodoro.begun && root.main ? Pomodoro.on(root.main) : Pomodoro.toggle() }
                    Knob { visible: Pomodoro.begun; size: 38; name: Pomodoro.task ? "check" : "x"; onClicked: Pomodoro.task ? Pomodoro.finish() : Pomodoro.reset() }
                }
            }

            // ==================== to do, the month, the note, the photos
            Print {
                x: 690; y: 96; width: 660; height: 466
                Head { part: "t"; text: "to do"; note: (Todo.tasks.length ? Todo.tasks.length + " left" : "all done") + (list.below > 0 ? `, ${list.below} below` : "") }
                Item {
                    id: fresh
                    readonly property bool on: board.typing === "new"
                    y: 72
                    width: parent.width; height: 48
                    Sign { x: 4; anchors.verticalCenter: parent.verticalCenter; size: 26; weight: 5; name: "plus"; color: root.c.print }
                    Word { visible: !fresh.on || !board.draft; x: 44; height: 44; verticalAlignment: Text.AlignVCenter; opacity: 0.85; font.pixelSize: 25; text: fresh.on ? "fri 18:00 call home" : "something new" }
                    MouseArea { anchors.fill: parent; enabled: !fresh.on; cursorShape: Qt.IBeamCursor; onClicked: board.write() }
                    Field { x: 44; width: parent.width - x - (read.visible ? read.width + 12 : 0); what: "new" }
                    Told { id: read; anchors.right: parent.right; y: 6; text: fresh.on && board.draft ? board.meaning || "enter" : "" }
                    Rectangle { visible: fresh.on; x: 44; y: 43; width: parent.width - 44; height: 4; color: root.c.mark }
                }
                ListView {
                    id: list
                    readonly property int below: board.tasks.length - Math.round((contentY + height) / 48)
                    readonly property int at: board.part === "t" ? board.at : -1
                    y: 122
                    width: parent.width; height: 336
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: board.tasks.length          // a number: the list stays where it is when one changes
                    onAtChanged: if (at >= 0) positionViewAtIndex(at, ListView.Contain)
                    delegate: Rectangle {
                        id: job
                        required property int index
                        readonly property var task: board.tasks[index] ?? null
                        readonly property bool done: task?.done ?? false
                        readonly property bool edits: board.typing === "edit" && board.edited === task
                        readonly property bool mine: !!task && board.task === task && !fresh.on
                        readonly property color ink: mine ? root.c.onMark : root.c.print
                        width: list.width; height: 48
                        color: mine ? root.c.mark : over.hovered ? root.c.rail : "transparent"
                        HoverHandler { id: over }
                        Rectangle {
                            x: 4; y: 11; width: 26; height: 26
                            color: "transparent"
                            border { width: 4; color: job.ink }
                            Sign { visible: job.done || box.containsMouse; opacity: job.done ? 1 : 0.5; anchors.centerIn: parent; size: 24; weight: 5; name: "check"; color: job.ink }
                            MouseArea { id: box; anchors { fill: parent; margins: -9 } hoverEnabled: true; onClicked: job.done ? Todo.untick(job.task) : Todo.tick(job.task) }
                        }
                        Word { visible: !job.edits; x: 44; width: due.x - x - 14; height: 48; verticalAlignment: Text.AlignVCenter; opacity: job.done ? 0.6 : 1; color: job.ink; font { pixelSize: 25; strikeout: job.done } text: job.task?.what ?? ""
                            MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: board.edit(job.task) } }
                        Loader { active: job.edits; x: 44; y: 2; width: due.x - x - 14; sourceComponent: Field { what: "edit"; color: root.c.onMark; selectionColor: root.c.onMark; selectedTextColor: root.c.mark } }
                        Strong { id: due; x: parent.width - width - (over.hovered && !job.edits ? 40 : 8); height: 48; verticalAlignment: Text.AlignVCenter; elide: Text.ElideNone; color: job.ink; font.pixelSize: 22; text: job.edits ? board.meaning || "enter" : job.done ? "done" : (Todo.late(job.task) ? "late " : "") + board.when(job.task) }
                        Knob { visible: over.hovered && !job.edits; anchors { right: parent.right; verticalCenter: parent.verticalCenter } size: 20; name: "x"; color: job.ink; onClicked: Todo.remove(job.task) }
                    }
                }
                Word { visible: !board.tasks.length; x: 44; y: 130; font.pixelSize: 25; text: "nothing left to do" }
            }

            Print {
                id: days
                x: 690; y: 590; width: 420; height: 440
                function turn(by) { const to = new Date(board.day.getFullYear(), board.day.getMonth() + by, 1); board.pick(to.getFullYear() === board.now.getFullYear() && to.getMonth() === board.now.getMonth() ? new Date() : to) }
                Head { part: "d"; room: 100; text: Settings.date(board.day, "MMMM").toLowerCase() }
                Row {
                    anchors.right: parent.right
                    y: -3; spacing: 4
                    Knob { name: "back"; onClicked: days.turn(-1) }
                    Knob { name: "on"; onClicked: days.turn(1) }
                }
                Repeater { model: Settings.weekdays; Word { required property string modelData; required property int index; x: index * 60; y: 72; width: 60; horizontalAlignment: Text.AlignHCenter; text: modelData.toLowerCase().slice(0, 2); font.pixelSize: 19 } }
                Repeater {
                    model: 42
                    Rectangle {
                        id: cell
                        required property int index
                        readonly property var one: board.month[index]
                        readonly property bool full: one.marked || one.today
                        readonly property color ink: full ? root.c.onMark : root.c.print
                        x: index % 7 * 60; y: 102 + Math.floor(index / 7) * 46
                        width: 60; height: 46
                        color: full ? root.c.mark : near.containsMouse ? root.c.rail : "transparent"
                        border { width: one.picked ? 4 : 0; color: root.c.print }
                        Strong { anchors { centerIn: parent; verticalCenterOffset: -2 } text: cell.one.date.getDate(); color: cell.ink; opacity: cell.one.inside || cell.full ? 1 : 0.5; font.pixelSize: 23 }
                        Rectangle { visible: cell.one.tasks > 0; anchors.horizontalCenter: parent.horizontalCenter; y: 36; width: Math.min(4, cell.one.tasks) * 10; height: 4; color: cell.ink }
                        MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; onClicked: board.pick(cell.one.date); onDoubleClicked: board.open(cell.one.date); onWheel: event => board.move(event.angleDelta.y > 0 ? -7 : 7) }
                    }
                }
            }
            // What stands on the day that is chosen, and the line to write on it.
            Print {
                id: plan
                readonly property bool on: board.typing === "day"
                readonly property var there: board.on(board.day).filter(task => !task.done)
                x: 690; y: 974; width: 660; height: 46
                Told { id: dated; y: 7; text: plan.on ? board.meaning : Settings.date(board.day, "ddd d MMM").toLowerCase() }
                Field { x: dated.width + 14; width: parent.width - x; what: "day" }
                Word { visible: !plan.on; x: dated.width + 14; width: parent.width - x; height: 46; verticalAlignment: Text.AlignVCenter; font.pixelSize: 23; text: plan.there.map(task => (task.time ? Settings.time(task.when) + " " : "") + task.what).join(", ") || (board.part === "d" ? "free, enter writes on it" : "nothing planned") }
                Rectangle { visible: plan.on; x: dated.width + 14; y: 43; width: parent.width - x; height: 4; color: root.c.mark }
            }
            // The note is a slip of paper that is stuck on.
            Paper {
                x: 1144; y: 596; width: 212; height: 356; rotation: board.typing === "note" ? 0 : 1.6
                color: root.light ? root.c.yellow : root.c.paper
                Cap { x: 14; y: 14; part: "n"; ink: root.c.ink; ground: parent.color }
                Huge { x: 56; y: 14; width: 146; height: 32; verticalAlignment: Text.AlignVCenter; color: root.c.ink; font.pixelSize: 21; text: Memo.trouble ? "not kept" : "note" }
                Word { visible: !Memo.text && board.typing !== "note"; x: 16; y: 62; width: 180; wrapMode: Text.Wrap; maximumLineCount: 3; color: root.c.soft; text: "nothing written yet" }
                Flickable {
                    id: leaf
                    x: 16; y: 60; width: 182; height: 284
                    clip: true
                    contentHeight: Math.max(height, note.implicitHeight)
                    boundsBehavior: Flickable.StopAtBounds
                    BoardText {
                        id: note
                        board: root.desk
                        width: leaf.width; height: leaf.contentHeight
                        color: root.c.ink; selectionColor: root.c.ink; selectedTextColor: root.c.paper
                        font { family: root.t.fonts.text; pixelSize: 21; weight: Font.DemiBold }
                        onCursorRectangleChanged: if (writes) leaf.contentY = Math.max(0, Math.min(cursorRectangle.y, Math.max(leaf.contentY, cursorRectangle.y + cursorRectangle.height - leaf.height)))
                        cursorDelegate: Rectangle { visible: note.writes; width: 4; color: root.c.orange }
                    }
                }
            }
            Print {
                x: 690; y: 1038; width: 660; height: 152
                Head { small: true; part: "s"; text: "screenshots"; note: Shots.said || (board.shot ? "enter copies, e draws, o opens" : board.shots.length ? "the newest " + board.shots[0].when : "none yet") }
                Repeater {
                    model: Math.min(4, board.shots.length)
                    Paper {
                        id: photo
                        required property int index
                        readonly property int first: board.part === "s" ? Math.max(0, Math.min(board.shots.length - 4, board.at - 1)) : 0
                        readonly property var one: board.shots[first + index] ?? null
                        readonly property bool mine: !!one && board.shot === one
                        x: index * 168; y: 48; width: 156; height: 100
                        rotation: mine ? 0 : [-2, 1.4, -1, 2][index]
                        color: mine ? root.c.mark : root.c.paper
                        Image { anchors { fill: parent; margins: 6 } source: photo.one?.url ?? ""; sourceSize.width: 320; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false; antialiasing: true }
                        MouseArea { anchors.fill: parent; onClicked: { board.goTo("s"); board.at = photo.first + photo.index } onDoubleClicked: board.run() }
                    }
                }
            }

            // ==================== the song, the machine, the loudness
            Print {
                id: deck
                readonly property var player: Media.player
                readonly property bool known: !!player?.lengthSupported && player.length > 0
                x: 1430; y: 96; width: 630; height: 280
                Head { text: Media.title.toLowerCase() || "nothing plays"; room: 0 }
                // The cover is a photo that is stuck on.
                Paper {
                    x: 0; y: 80; width: 136; height: 136; rotation: -3
                    Slap { visible: !cover.visible; t: root.t; name: "music"; anchors.centerIn: parent; width: 104 }
                    Image { id: cover; visible: status === Image.Ready; anchors { fill: parent; margins: 7 } source: Media.cover; sourceSize.width: 280; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false; antialiasing: true }
                }
                Word { x: 164; y: 76; width: 466; font.pixelSize: 25; text: Media.artist.toLowerCase() || (deck.player ? "unknown" : "no player is open") }
                Word { x: 164; y: 110; width: 466; font.pixelSize: 22; text: Lyrics.here ? "“" + (Lyrics.line || "only the music") + "”" : Media.album ? "from " + Media.album.toLowerCase() : "" }
                Row {
                    x: 156; y: 154; spacing: 8
                    Knob { size: 38; name: "prev"; enabled: Media.canPrevious; onClicked: Media.previous() }
                    Knob { size: 38; name: Media.playing ? "pause" : "play"; enabled: !!deck.player; onClicked: Media.toggle() }
                    Knob { size: 38; name: "next"; enabled: Media.canNext; onClicked: Media.next() }
                    Cap { y: 10; key: "space"; act: () => Media.toggle() }
                }
                Strong { visible: Mpris.players.values.length > 1; anchors.right: parent.right; y: 168; width: Math.min(implicitWidth, 150); font { pixelSize: 21; underline: true } text: Notifs.clean(deck.player?.identity ?? "", 12).toLowerCase() + " ›"
                    MouseArea { anchors { fill: parent; margins: -8 } onClicked: { const all = Mpris.players.values; Media.chosen = all[(all.indexOf(deck.player) + 1) % all.length].dbusName } } }
                Code { x: 86; y: 236; width: 458; height: 36; seed: 5; part: deck.known ? deck.player.position / deck.player.length : 0; ink: root.c.print; rest: root.c.rail }
                MouseArea { x: 86; y: 228; width: 458; height: 52; enabled: deck.known && deck.player.canSeek; onPressed: event => deck.player.position = Math.max(0, Math.min(1, event.x / width)) * deck.player.length }
                Strong { y: 240; text: deck.known ? Media.time.split(" / ")[0] : "--:--"; font.pixelSize: 23 }
                Strong { anchors.right: parent.right; y: 240; text: deck.known ? Media.time.split(" / ")[1] ?? "" : "--:--"; font.pixelSize: 23 }
            }

            Print {
                x: 1430; y: 402; width: 630; height: 428
                readonly property int minutes: Math.floor(parseFloat(uptime.text()) / 60) || 0
                Head { part: "p"; text: "machine"; note: "up " + (parent.minutes >= 1440 ? Math.floor(parent.minutes / 1440) + " d " : "") + (parent.minutes >= 60 ? Math.floor(parent.minutes / 60) % 24 + " h " : "") + parent.minutes % 60 + " min" }
                Repeater {
                    id: machine
                    readonly property var rows: [["cpu", Stats.cpu, isNaN(Stats.cpuHeat) ? "" : Math.round(Stats.cpuHeat) + "°"], ["gpu", Stats.gpu, isNaN(Stats.gpuHeat) ? "" : Math.round(Stats.gpuHeat) + "°"], ["mem", 100 * Stats.memory / Stats.memoryAll, Math.round(Stats.memory) + " gb"]]
                    model: 3          // a number: a meter stays while its words change
                    Item {
                        id: load
                        required property int index
                        readonly property var one: machine.rows[index]
                        x: index * 220; y: 78; width: 190; height: 76
                        Huge { id: big; height: 40; verticalAlignment: Text.AlignVCenter; font.pixelSize: 34; text: isNaN(load.one[1]) ? "–" : Math.round(load.one[1]) }
                        Word { anchors.right: parent.right; y: 10; width: Math.min(implicitWidth, 190 - big.implicitWidth - 2); font.pixelSize: 18; text: load.one[0] + " " + load.one[2] }
                        Code { y: 46; width: 190; height: 26; seed: 34 + load.index; part: load.one[1] / 100; ink: root.c.print; rest: root.c.rail }
                    }
                }
                Word { visible: !board.programs.length; y: 176; text: "counting who works" }
                Repeater {
                    model: board.programs.length
                    Rectangle {
                        id: work
                        required property int index
                        readonly property var one: board.programs[index] ?? null
                        readonly property bool mine: board.part === "p" && board.at === index
                        readonly property color ink: mine ? root.c.onMark : root.c.print
                        visible: !!one
                        y: 166 + index * 52; width: 630; height: 52
                        color: mine ? root.c.mark : on.hovered ? root.c.rail : "transparent"
                        HoverHandler { id: on }
                        MouseArea { anchors.fill: parent; onClicked: { board.goTo("p"); board.at = work.index } onDoubleClicked: board.run() }
                        Emblem { x: 0; y: 0; width: 52; t: root.t; rotation: [-5, 4, -3, 6, -4][work.index]; app: work.one ?? ({ name: " ", emblem: "", icon: "" }) }
                        Word { x: 66; width: 150; height: 52; verticalAlignment: Text.AlignVCenter; color: work.ink; font.pixelSize: 24; text: work.one?.name ?? "" }
                        Code { x: 226; y: 14; width: 200; height: 24; seed: 60 + work.index; part: Math.min(1, (work.one?.cpu ?? 0) / 100); ink: work.ink; rest: work.mine ? Qt.alpha(root.c.onMark, 0.25) : root.c.rail }
                        Strong { x: 432; width: 62; height: 52; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter; color: work.ink; font.pixelSize: 23; text: Math.round(work.one?.cpu ?? 0) }
                        Word { x: 500; width: 88; height: 52; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter; color: work.ink; font.pixelSize: 20; text: (work.one?.memory ?? 0).toFixed(1) + " gb" }
                        Knob { anchors { right: parent.right; rightMargin: -4; verticalCenter: parent.verticalCenter } size: 20; name: "x"; color: work.ink; onClicked: { board.goTo("p"); board.at = work.index; Busiest.ask(work.one) } }
                    }
                }
            }

            Print {
                x: 1430; y: 846; width: 630; height: 200
                Head { small: true; part: "v"; text: "loudness"; link: Audio.speakers.length > 1; note: Audio.name(Audio.speaker).toLowerCase() + (link ? " ›" : ""); onPressed: board.output() }
                Repeater {
                    model: Math.min(4, board.voices.length)
                    Rectangle {
                        id: voice
                        required property int index
                        readonly property int nth: (board.part === "v" ? 4 * Math.floor(board.at / 4) : 0) + index
                        readonly property var one: board.voices[nth] ?? null
                        readonly property bool mine: board.part === "v" && board.at === nth
                        readonly property bool dim: one?.muted ?? false
                        readonly property color ink: mine ? root.c.onMark : root.c.print
                        visible: !!one
                        y: 42 + index * 40; width: 630; height: 40
                        color: mine ? root.c.mark : "transparent"
                        Word { x: 8; width: 172; height: 40; verticalAlignment: Text.AlignVCenter; color: voice.ink; font { pixelSize: 23; strikeout: voice.dim } text: voice.one?.name ?? "" }
                        Code { x: 188; y: 8; width: 360; height: 24; seed: 74 + voice.nth; part: voice.dim ? 0 : voice.one?.volume ?? 0; ink: voice.ink; rest: voice.mine ? Qt.alpha(root.c.onMark, 0.25) : root.c.rail }
                        MouseArea {
                            x: 188; width: 360; height: 40
                            preventStealing: true
                            function go(x) { board.goTo("v"); board.at = voice.nth; board.loud(voice.one, x / width) }
                            onPressed: event => go(event.x)
                            onPositionChanged: event => go(event.x)
                            onWheel: event => board.loud(voice.one, voice.one.volume + (event.angleDelta.y > 0 ? 0.05 : -0.05))
                        }
                        Strong { anchors { right: parent.right; rightMargin: 8 } height: 40; verticalAlignment: Text.AlignVCenter; color: voice.ink; font.pixelSize: 23; text: voice.dim ? "off" : Math.round(100 * (voice.one?.volume ?? 0)); MouseArea { anchors { fill: parent; margins: -6 } onClicked: board.mute(voice.one) } }
                    }
                }
            }
            Print {
                x: 1430; y: 1062; width: 630; height: 128
                // the disks: a click opens one
                Repeater {
                    model: Math.min(2, Stats.disks.length)
                    Item {
                        id: disk
                        required property int index
                        readonly property var one: Stats.disks[index] ?? Stats.disks[0]
                        y: index * 38; width: 630; height: 38
                        Word { x: 8; width: 172; height: 38; verticalAlignment: Text.AlignVCenter; font { pixelSize: 23; underline: opens.containsMouse } text: disk.one.path === "/" ? "disk" : disk.one.name }
                        Code { x: 188; y: 8; width: 240; height: 22; seed: 90 + disk.index; part: disk.one.used / disk.one.all; ink: root.c.print; rest: root.c.rail }
                        Strong { anchors { right: parent.right; rightMargin: 8 } height: 38; verticalAlignment: Text.AlignVCenter; font.pixelSize: 21; text: Math.round(disk.one.all - disk.one.used) + " gb free" }
                        MouseArea { id: opens; anchors.fill: parent; hoverEnabled: true; onClicked: { root.leave(); Quickshell.execDetached(["xdg-open", disk.one.path]) } }
                    }
                }
                Cap { y: 88; part: "u" }
                Word {
                    x: 46; y: 82; width: 330; height: 44
                    verticalAlignment: Text.AlignVCenter
                    font.pixelSize: 23
                    text: Updates.busy ? "looking for updates" : Updates.state === "failed" ? "updates: no answer" : Updates.state !== "known" ? "updates: not known" : !Updates.list.length ? "up to date" : Updates.list.length + (Updates.list.length === 1 ? " update" : " updates") + (Updates.restart ? ", then a restart" : "")
                    MouseArea { anchors.fill: parent; enabled: Updates.list.length > 0; onClicked: Busy.toggle("config", "updates") }
                }
                Cap { id: install; visible: Updates.list.length > 0; x: 384; y: 88; key: "install"; act: () => { board.goTo("u"); Updates.install() } }
                Word { anchors { right: parent.right; rightMargin: 8 } y: 82; height: 44; width: Math.min(implicitWidth, 140); verticalAlignment: Text.AlignVCenter; font.pixelSize: 21; text: Net.online ? "↓ " + Net.rate + " mb/s" : "no net" }
            }

            // ==================== the eight switches: a sticker that is off has left its place on the sheet
            Print {
                x: 52; y: 1206; width: 2008; height: 190
                Repeater {
                    model: 8
                    Item {
                        id: sw
                        required property int index
                        readonly property var one: board.switches[index]
                        x: index * 254; width: 230; height: 190
                        opacity: one.here ? 1 : 0.5
                        Slap { t: root.t; name: sw.index < 7 ? sw.one.name : ""; off: !sw.one.on; opacity: off && !root.light ? 0.28 : 1; x: 46; y: hit.containsMouse ? -4 : 0; width: 124; rotation: sw.one.on ? [-6, 5, -4, 6, -5, 4, -6][sw.index] : 0 }
                        // The power has no sticker of its own: how fast, as a full, a half or an empty round one.
                        Rectangle {
                            visible: sw.index === 7
                            x: 53; y: 8; width: 108; height: 108; radius: 54
                            color: sw.one.on ? root.c.yellow : root.c.rail
                            border { width: 7; color: root.c.paper }
                            Sign { anchors.centerIn: parent; size: 150; weight: 1.2; name: "bolt"; color: sw.one.on ? root.c.ink : root.c.paper }
                        }
                        Cap { x: 4; y: 4; key: String(sw.index + 1); act: () => sw.one.press() }
                        Strong { y: 126; width: 216; horizontalAlignment: Text.AlignHCenter; text: sw.one.label; font.pixelSize: 23 }
                        Word { y: 156; width: 216; horizontalAlignment: Text.AlignHCenter; text: sw.one.detail.replace("mullvad · ", ""); font.pixelSize: 20 }
                        MouseArea { id: hit; anchors.fill: parent; z: -1; enabled: sw.one.here; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? sw.one.more() : sw.one.press() }
                    }
                }
            }
            Row {
                x: 1430; y: 58
                width: 630
                layoutDirection: Qt.RightToLeft
                spacing: 10
                Cap { key: "esc"; act: () => root.leave() }
                Cap { key: "?"; act: () => board.help = true }
            }
        }

        // ---- a label over it all: the question, or the keys
        Rectangle { visible: board.help || !!board.question; anchors.fill: parent; color: "#b314183a"; MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: board.question ? board.answer(false) : board.help = false } }
        Label {
            id: ask
            readonly property var q: board.question
            visible: board.help || !!q
            t: root.t; c: root.c
            anchors.centerIn: parent
            width: q ? 780 : 980; height: q ? 270 : 610
            title: q ? q.title : "every key"
            coded: true; stops: true
            Txt { visible: !!ask.q; t: root.t; x: 30; y: 96; width: parent.width - 60; color: root.c.fg; font.pixelSize: 25; text: ask.q?.line ?? "" }
            Row {
                x: 30; y: 168
                spacing: 14
                Repeater {
                    model: ask.q ? [ask.q.no, ask.q.yes] : []
                    Rectangle {
                        id: answer
                        required property string modelData
                        required property int index
                        readonly property bool on: board.sure === (index === 1)
                        width: said.implicitWidth + 44; height: 60
                        color: on ? root.c.mark : root.c.ghost
                        Strong { id: said; anchors.centerIn: parent; color: answer.on ? root.c.onMark : root.c.fg; font.pixelSize: 24; text: answer.modelData }
                        MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: board.sure = answer.index === 1; onClicked: board.answer(answer.index === 1) }
                    }
                }
            }
            Repeater {
                model: ask.q ? [] : board.keys
                Item {
                    id: hint
                    required property var modelData
                    required property int index
                    x: 36 + 460 * (index >> 3); y: 100 + 60 * (index & 7)
                    Cap { key: hint.modelData[0]; ink: root.c.fg; ground: root.c.card; act: () => {} }
                    Word { x: 130; y: 2; color: root.c.fg; font.pixelSize: 25; text: hint.modelData[1] }
                }
            }
        }
    }
}
