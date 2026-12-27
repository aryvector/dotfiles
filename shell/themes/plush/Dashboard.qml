import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import Quickshell.Widgets
import qs.core
import qs.services
import "words.js" as Words

// The day, as a quilt: eight patches sewn together, and the toys sit on its edge. The eels behind it are as tall as the machine
// works, from the cloud the rain hangs hour by hour, two sharks grow with the song and the focus, a fin comes up where a switch
// is on. Super+Shift+X or a click on the time; Esc closes it. What it can do is in services/Board.qml.
PanelWindow {
    id: root
    required property var t
    required property var bar
    readonly property bool light: Look.light
    readonly property var c: light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property var deep: light ? Object.assign({}, c, { fg: c.onNavy, muted: "#cdd4e6" }) : c      // what lies on navy
    readonly property var cloth: light
        ? { plain: [c.cloth0, c.cloth1, c.seam], pink: [c.pink0, c.pink1, c.pinkSeam], navy: ["#465378", c.navy, "#aab6d6"], sea: [c.fur0, c.fur1, "#4f7f99"], water: ["#e6f1f8", c.pale, "#7fa5ba"] }
        : { plain: [c.cloth0, c.cloth1, "#a893c4"], pink: [c.pink0, c.pink1, "#d9a0b5"], navy: [c.navy, "#202650", "#8f9ad0"], sea: ["#4d7097", "#38567d", "#a9c9e2"], water: ["#37406f", c.navy, "#8f9ad0"] }
    readonly property real unit: Math.min(screen.height / 1440, screen.width / 2000)      // as the bar
    readonly property real wide: screen.width / unit
    readonly property real high: screen.height / unit
    readonly property real fits: Math.min(1, wide / 2560)       // a screen that is less wide gets all of it smaller
    readonly property var player: Media.player
    readonly property var desk: board          // inside a component `board: board` would mean itself
    property int diskAt: 0
    property real openedAt: Date.now()
    function leave() { if (Busy.sheet === "dashboard") Busy.sheet = "" }      // not the one that comes after it

    screen: bar.screen
    color: c.bg
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-dashboard"
    margins.top: Math.round(46 * unit)      // behind the foam: its waves go on in here
    HyprlandFocusGrab { active: true; windows: [root, root.bar]; onCleared: root.leave() }
    Loader { active: Quickshell.env("ARYSHELL_BENCH") === "1"; sourceComponent: FrameLog { openedAt: root.openedAt; running: Busy.sheet === "dashboard" } }
    FileView { id: uptime; path: "/proc/uptime"; blockLoading: true; printErrors: false }
    Connections { target: board; function onNowChanged() { uptime.reload() } }

    // A day that is clicked while words stand in the line of another one: the words come along.
    function choose(date) { if (board.typing === "day") board.day = date; else board.open(date) }
    function turn(months) {
        const last = new Date(board.day.getFullYear(), board.day.getMonth() + months + 1, 0), to = new Date(last.getFullYear(), last.getMonth(), Math.min(board.day.getDate(), last.getDate()));
        if (board.typing === "day") board.day = to; else board.pick(to);
    }

    // ---- the pieces. base: where a line of text stands, end and mid: where it ends or has its middle, as in a drawing.
    component Word: Txt {
        property real base: 0
        property real end: 0
        property real mid: 0
        t: root.t; color: root.c.fg
        x: end ? end - width : mid ? mid - width / 2 : 0
        y: base ? base - baselineOffset : 0
    }
    component Fat: Big {
        property real base: 0
        property real end: 0
        property real mid: 0
        t: root.t; color: root.c.fg
        x: end ? end - width : mid ? mid - width / 2 : 0
        y: base ? base - baselineOffset : 0
    }
    component Patch: Cushion {
        property string part
        property var tones: root.cloth.plain
        property bool lit: part !== "" && board.part === part
        c: root.c
        pull: 0; corner: 40
        high: tones[0]; low: tones[1]; seam: lit ? root.light && tones !== root.cloth.navy ? root.c.accText : root.c.stripe : tones[2]
    }
    // The letter of a part, sewn on it. It is pink while the part has the keys.
    component Chip: Rectangle {
        id: chip
        property string part
        property string text: part
        readonly property bool lit: part !== "" && board.part === part
        signal clicked
        width: Math.max(34, name.implicitWidth + 18); height: 34; radius: 12
        color: lit ? root.c.acc : root.c.stripe
        border { width: 3.5; color: root.c.line }
        onClicked: if (part === "t") board.write(); else if (part === "n") board.note(); else if (part) board.goTo(part)
        Txt { id: name; t: root.t; anchors.centerIn: parent; text: chip.text; color: root.c.onAcc; font { pixelSize: 20; weight: Font.DemiBold } }
        MouseArea { anchors { fill: parent; margins: -8 } onClicked: chip.clicked() }
    }
    component Btn: Pill { t: root.t; c: root.c; tone: root.c.acc; letters: on ? root.c.onAcc : root.c.fg; height: 46 }
    component Knob: Rectangle {
        id: knob
        property string sign
        property color ink: root.c.fg
        readonly property alias hovered: over.containsMouse
        signal clicked
        width: 44; height: 44; radius: height / 2
        color: over.containsMouse ? root.c.acc : root.c.field
        border { width: 4; color: root.c.line }
        Sign { anchors.centerIn: parent; size: knob.height * 0.54; weight: 3.4; name: knob.sign; color: over.containsMouse ? root.c.onAcc : knob.ink }
        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: knob.clicked() }
    }
    component Heart: Shape {
        property real size: 72
        property color fill: root.c.stripe
        width: 72; height: 72
        scale: size / 72
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: root.c.line; strokeWidth: 5; joinStyle: ShapePath.RoundJoin; fillColor: fill; PathSvg { path: "M36 64C8 45 4 28 10 18S31 7 36 20C41 7 55 8 62 18S64 45 36 64z" } }
    }
    component Field: BoardField {
        board: root.desk
        verticalAlignment: TextInput.AlignVCenter
        color: root.c.fg; selectionColor: root.c.acc; selectedTextColor: root.c.onAcc
        font { family: root.t.fonts.text; pixelSize: 25; weight: Font.Medium }
        cursorDelegate: Rectangle { width: 4; radius: 2; color: root.c.accText }
    }
    component Tube: Rectangle {         // a bar in a program: how much of it
        property real value: 0
        property color ink: root.c.fur
        radius: height / 2
        color: root.c.field
        border { width: 3; color: root.c.line }
        Rectangle { visible: parent.value > 0; width: Math.max(height, parent.width * Math.min(1, parent.value)); height: parent.height; radius: parent.radius; color: parent.ink; border { width: 3; color: root.c.line } }
    }

    Wall { y: -root.margins.top; width: root.width; height: root.screen.height; c: root.c; light: root.light; stars: [[0.24, 0.077, 32, -10], [0.712, 0.076, 28, 14], [0.548, 0.083, 24, 10], [0.005, 0.226, 24, -8]] }
    MouseArea { anchors.fill: parent; onClicked: board.stop() }

    FocusScope {
        y: -root.margins.top
        width: root.wide; height: root.high
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => board.key(event)
        Board { id: board; onLeave: root.leave() }

        Foam { y: -4; width: parent.width; c: root.c }

        Item {
            id: all
            width: 2560; height: 1440
            scale: root.fits
            transformOrigin: Item.TopLeft
            x: (root.wide - 2560 * root.fits) / 2; y: (parent.height - 1440 * root.fits) / 2

            // ---- the date, and what is new
            Item {
                readonly property string word: Settings.date(board.now, "dddd").toLowerCase()
                x: 66; y: 88; width: 480; height: 170
                scale: Math.min(1, 470 / day.implicitWidth)
                transformOrigin: Item.BottomLeft
                Halo { y: day.y + 14; t: root.t; c: root.c; rim: root.c.drop; color: root.c.drop; thick: 24; font.pixelSize: 140; text: parent.word }
                Halo { id: day; y: 130 - baselineOffset; t: root.t; c: root.c; rim: root.c.line; color: root.c.digit; thick: 24; font.pixelSize: 140; text: parent.word }
            }
            Word { x: 74; base: 290; width: 480; font { pixelSize: 33; weight: Font.DemiBold } text: Settings.date(board.now, "d MMMM").toLowerCase() + ", week " + board.week }
            Word { readonly property int minutes: Math.floor(parseFloat(uptime.text()) / 60) || 0; x: 74; base: 334; color: root.light ? root.c.fg : root.c.muted; font.pixelSize: 23; text: "up " + (minutes >= 1440 ? Math.floor(minutes / 1440) + " d " : "") + (minutes >= 60 ? Math.floor(minutes / 60) % 24 + " h" : minutes + " min") + (minutes >= 60 && minutes < 1440 ? " " + minutes % 60 : "") }
            Chip { x: 214; y: 309; part: "u" }
            Word {
                x: 260; base: 334; width: 290
                color: Updates.list.length ? root.light ? root.c.fg : root.c.accText : root.light ? root.c.fg : root.c.muted
                font { pixelSize: 23; weight: Font.DemiBold; underline: news.containsMouse }
                text: Updates.busy ? "looking for updates" : Updates.state === "failed" ? "no answer" : Updates.state !== "known" ? "updates not known" : !Updates.list.length ? "everything is new" : Updates.list.length + (Updates.list.length === 1 ? " update" : " updates")
                MouseArea { id: news; anchors { fill: parent; margins: -8 } enabled: Updates.list.length > 0; hoverEnabled: enabled; onClicked: Busy.toggle("config", "updates") }
            }
            Btn { visible: Updates.list.length > 0; x: 74; y: 354; width: 236; on: board.part === "u"; sign: "down"; text: Updates.list.length === 1 ? "install it" : "install them"; onClicked: { board.goTo("u"); Updates.install() } }
            Word { visible: Updates.list.length > 0 && Updates.restart; x: 326; base: 385; color: root.light ? root.c.fg : root.c.muted; font.pixelSize: 21; text: "then a restart" }
            Word { x: 74; base: Updates.list.length ? 434 : 380; width: 470; color: root.light ? root.c.fg : root.c.muted; font.pixelSize: 21; text: Net.online ? `net ${Net.rate} mb/s in, ${Net.up} out` : "no network" }

            // ---- the eels stand behind the quilt, as tall as the machine works. A click on the last one shows the next disk.
            Repeater {
                model: 4
                Item {
                    id: eel
                    required property int index
                    readonly property var disk: Stats.disks[root.diskAt % Math.max(1, Stats.disks.length)] ?? { name: "disk", path: "/", used: Stats.disk, all: Stats.diskAll }
                    readonly property string kind: ["cpu", "gpu", "memory", "disk"][index]
                    readonly property real value: Math.max(0, Math.min(1, [Stats.cpu / 100, Stats.gpu / 100, Stats.memory / Stats.memoryAll, disk.used / disk.all][index] || 0))
                    readonly property string says: ["cpu", "gpu"].includes(kind) ? Math.round(100 * value) + " %" : kind === "memory" ? Stats.memory.toFixed(1) + " gb" : Math.round(disk.all - disk.used) + " gb"
                    readonly property string more: kind === "cpu" ? isNaN(Stats.cpuHeat) ? "" : Math.round(Stats.cpuHeat) + "°" : kind === "gpu" ? isNaN(Stats.gpuHeat) ? "" : Math.round(Stats.gpuHeat) + "°" : kind === "memory" ? "of " + Math.round(Stats.memoryAll)
                        : "free" + (Stats.disks.length > 1 ? `, ${root.diskAt % Stats.disks.length + 1} of ${Stats.disks.length}` : "")
                    visible: kind === "cpu" ? !isNaN(Stats.cpu) : kind === "gpu" ? !isNaN(Stats.gpu) : true
                    x: 1836 + 170 * index
                    Sewn {
                        t: root.t; light: root.light; name: "eel-" + eel.kind
                        y: 462 - (168 + 162 * eel.value); width: 119; height: 378
                        Behavior on y { enabled: Look.motion === "full"; NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
                        MouseArea { width: 84; height: parent.height; enabled: eel.kind === "disk" && Stats.disks.length > 1; onClicked: root.diskAt = (root.diskAt + 1) % Stats.disks.length }
                    }
                    Fat { x: 84; base: 398; width: eel.index < 3 ? 86 : 126; font { pixelSize: 22; underline: folder.containsMouse } text: eel.kind === "disk" && Stats.disks.length > 1 ? eel.disk.name.toLowerCase() : eel.kind }
                    Word { x: 84; base: 422; color: eel.value > 0.85 && !root.light ? root.c.accText : root.c.fg; font { pixelSize: 21; weight: Font.DemiBold } text: eel.says }
                    Word { x: 84; base: 446; width: 130; color: root.light ? root.c.fg : root.c.muted; font.pixelSize: 20; text: eel.more }
                    MouseArea { id: folder; x: 84; y: 376; width: 126; height: 76; enabled: eel.kind === "disk"; hoverEnabled: enabled; onClicked: { root.leave(); Quickshell.execDetached(["xdg-open", eel.disk.path]) } }
                }
            }
            Sewn { t: root.t; light: root.light; name: "toys"; x: 1386; y: 164; width: 412; height: 298 }

            // ---- the cloud, and the rain that hangs from it hour by hour
            Item {
                id: sky
                readonly property var now: Weather.now?.current ?? null
                readonly property bool night: { const day = Weather.now?.daily; return !!day?.sunrise?.[0] && (board.now < new Date(day.sunrise[0]) || board.now > new Date(day.sunset[0])) }
                z: town.open ? 2 : 0
                Repeater {
                    model: Weather.rain.length
                    Item {
                        id: hour
                        required property int index
                        readonly property var one: Weather.rain[index] ?? { at: "", rain: 0 }
                        readonly property int drops: one.rain < 0.1 ? 0 : Math.max(1, Math.min(3, Math.round(one.rain * 1.3)))
                        x: 606 + 63 * index
                        Rectangle { x: -1.25; y: 296; width: 2.5; height: hour.drops ? 24 + 28 * hour.drops : 34; color: root.light ? root.c.line : root.c.muted }
                        Rectangle { visible: !hour.drops; x: -6; y: 326; width: 12; height: 12; radius: 6; color: root.light ? root.c.line : root.c.muted }
                        Shape {
                            visible: hour.drops > 0
                            y: 322
                            scale: hour.one.rain < 0.4 ? 0.8 : 1
                            transformOrigin: Item.Top
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath { strokeColor: root.c.line; strokeWidth: 3.5; joinStyle: ShapePath.RoundJoin; fillColor: root.c.fur0; PathSvg { path: Array.from({ length: hour.drops }, (_, i) => `M0 ${28 * i - 8}C-5 ${28 * i} -10 ${28 * i + 5} -10 ${28 * i + 12}a10 10 0 0 0 20 0C10 ${28 * i + 5} 5 ${28 * i} 0 ${28 * i - 8}z`).join("") } }
                        }
                        Word { mid: 0.01; base: 434; color: hour.drops || root.light ? root.c.fg : root.c.muted; font { pixelSize: 20; weight: Font.DemiBold } text: hour.one.at }
                    }
                }
                Sewn { t: root.t; light: root.light; name: "clouds"; x: 560; y: 82; width: 800; height: 232 }
                Sign { visible: !!sky.now; x: 632; y: 176; size: 66; weight: 2.2; name: Words.sky(sky.now?.weather_code ?? 3, sky.night); color: root.c.fg }
                Fat { visible: !!sky.now; x: 716; base: 244; font.pixelSize: 92; transformOrigin: Item.Left; scale: Math.min(1, 124 / implicitWidth); text: sky.now ? Math.round(sky.now.temperature_2m) + "°" : "" }
                Sign { visible: !sky.now; x: 716; y: 164; size: 90; weight: 2; name: "cloud"; color: root.c.muted }
                Word { id: weather; x: 850; base: 192; font { pixelSize: 27; weight: Font.DemiBold } text: sky.now ? Weather.name(sky.now.weather_code) : Weather.place ? "no answer yet" : "it tells the weather, too" }
                Town { id: town; t: root.t; x: open ? 842 : sky.now ? weather.x + weather.width + 12 : 850; y: open ? 204 : sky.now ? 160 : 200; width: open ? 460 : sky.now ? 1134 - x : 280; size: 22; radius: 20; ink: sky.now && !open ? root.c.muted : root.c.fg; accent: root.c.accText; ground: root.c.field; faint: root.c.muted; family: root.t.fonts.text }
                Word { visible: !!sky.now && !town.open; x: 850; base: 226; width: 284; font.pixelSize: 22; text: sky.now ? (Weather.feels ? `feels ${Weather.feels}, ` : "") + `wind ${Math.round(sky.now.wind_speed_10m)} km/h` : "" }
                Word { visible: !!sky.now && !town.open; x: 850; base: 258; width: 290; color: Weather.rainWords ? root.c.accText : root.c.muted; font { pixelSize: 22; weight: Font.DemiBold } text: Weather.rainWords || "dry for twelve hours" }
                Repeater {
                    model: Weather.days.slice(0, 3)
                    Item {
                        id: later
                        required property var modelData
                        required property int index
                        visible: !town.open
                        x: 1162 + index * 54
                        Word { mid: 0.01; base: 186; font { pixelSize: 20; weight: Font.DemiBold } text: later.modelData.at }
                        Sign { x: -15; y: 196; size: 30; name: Words.sky(later.modelData.code, false); color: root.c.fg }
                        Word { mid: 0.01; base: 254; font { pixelSize: 22; weight: Font.DemiBold } text: later.modelData.warm }
                    }
                }
            }
            Row {
                x: 2540 - width; y: 100; spacing: 12
                Chip { text: "esc"; onClicked: root.leave() }
                Word { y: 4; font.pixelSize: 21; text: "close" }
                Chip { text: "?"; onClicked: board.help = true }
                Word { y: 4; font.pixelSize: 21; text: "keys" }
            }

            // ---- the quilt
            Rectangle { x: 30; y: 470; width: 2500; height: 956; radius: 48; color: Qt.alpha(root.c.drop, 0.44) }

            // ---- to do, with the note as a pocket on it
            Patch { x: 30; y: 458; width: 660; height: 952; part: "t"; lit: board.part === "t" || board.part === "n" }
            Chip { x: 68; y: 498; part: "t" }
            Fat { x: 114; base: 532; font.pixelSize: 44; text: "to do" }
            Word { readonly property int open: board.tasks.filter(task => !task.done).length; end: 648; base: 528; color: root.c.muted; text: board.tasks.length ? `${open} open, ${board.tasks.length - open} done` : "" }
            Rectangle { x: 64; y: 556; width: 592; height: 60; radius: 30; color: root.c.field; border { width: 5; color: board.typing === "new" ? root.c.acc : root.c.line } }
            Rectangle { x: 76; y: 568; width: 36; height: 36; radius: 18; color: root.c.acc; Sign { anchors.centerIn: parent; size: 24; weight: 4; name: "plus"; color: root.c.onAcc } }
            Word { visible: board.typing !== "new"; x: 128; base: 595; color: root.c.muted; font.pixelSize: 24; text: "fri 18:00 call home" }
            MouseArea { x: 64; y: 556; width: 592; height: 60; cursorShape: Qt.IBeamCursor; onClicked: if (board.typing !== "new") board.write() }
            Field { what: "new"; x: 126; y: 556; width: read.x - 12 - x; height: 60 }
            Word { id: read; visible: board.typing === "new"; end: 636; base: 594; color: board.meaning ? root.c.accText : root.c.muted; font { pixelSize: 20; weight: Font.DemiBold } text: board.meaning || "enter adds" }
            ListView {
                id: list
                readonly property int at: board.tasks.indexOf(board.task)
                x: 60; y: 628; width: 600; height: 496
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: board.tasks.length           // a number: the list stays where it is when one changes
                onAtChanged: if (at >= 0) positionViewAtIndex(at, ListView.Contain)
                delegate: Item {
                    id: job
                    required property int index
                    readonly property var task: board.tasks[index] ?? null
                    readonly property bool done: task?.done ?? false
                    readonly property bool mine: !!task && board.task === task && board.typing !== "new"
                    readonly property bool edits: board.typing === "edit" && board.edited === task
                    readonly property bool late: !!task && Todo.late(task)
                    readonly property bool focused: !!task && Pomodoro.task === task
                    readonly property bool picked: board.part === "d" && !!task?.when && board.iso(task.when) === board.iso(board.day)
                    readonly property string due: done ? "" : (late ? "late, " : "") + board.when(task).replace(/^today (?=\d)/, "")
                    width: list.width; height: 62
                    HoverHandler { id: over }
                    Rectangle { visible: job.mine || job.edits || job.picked || over.hovered; anchors { fill: parent; margins: 3 } radius: 26; color: job.edits ? root.c.field : job.mine ? root.c.raised : Qt.alpha(root.c.raised, 0.5); border { width: job.mine ? 4 : 0; color: root.c.acc } }
                    Rectangle {
                        x: 12; y: 14; width: 34; height: 34; radius: 12
                        color: job.done ? root.c.acc : box.containsMouse ? root.c.raised : root.c.field
                        border { width: 4; color: root.c.line }
                        Sign { visible: job.done; anchors.centerIn: parent; size: 24; weight: 4; name: "check"; color: root.c.onAcc }
                        MouseArea { id: box; anchors { fill: parent; margins: -12 } hoverEnabled: true; onClicked: job.done ? Todo.untick(job.task) : Todo.tick(job.task) }
                    }
                    Word {
                        visible: !job.edits
                        x: 64; base: 41; width: 588 - x - 16 - Math.max(84, when.width + (job.focused ? 40 : 0))
                        color: job.done ? root.c.muted : root.c.fg
                        font { pixelSize: 26; strikeout: job.done; weight: job.focused || job.late || job.picked ? Font.DemiBold : Font.Medium }
                        text: job.task?.what ?? ""
                        MouseArea { x: -8; y: -14; width: parent.width + 8; height: 60; cursorShape: Qt.IBeamCursor; onClicked: board.edit(job.task) }
                    }
                    Fat { id: when; visible: !job.edits && !over.hovered; end: 588; base: 40; color: job.late || job.due && board.iso(job.task.when) === board.iso(board.now) ? root.c.accText : root.c.fg; font.pixelSize: 22; text: job.due }
                    Sign { visible: job.focused && when.visible; x: 588 - (when.text ? when.width + 40 : 28); y: 17; size: 27; weight: 3; name: "timer"; color: root.c.accText }
                    Row {
                        visible: over.hovered && !job.edits
                        x: 588 - width; y: 12; spacing: 6
                        Knob { visible: !job.done; width: 38; height: 38; sign: "timer"; onClicked: Pomodoro.on(job.task) }
                        Knob { width: 38; height: 38; sign: "x"; onClicked: Todo.remove(job.task) }
                    }
                    Loader { active: job.edits; x: 62; width: told.x - 84; height: 62; sourceComponent: Field { what: "edit" } }
                    Word { id: told; visible: job.edits; end: 580; base: 39; color: root.c.accText; font { pixelSize: 19; weight: Font.DemiBold } text: job.edits ? board.meaning || "no day" : "" }
                }
            }
            Word { visible: !board.tasks.length; x: 74; base: 672; font.pixelSize: 28; text: "nothing left to do." }
            Word { readonly property int below: board.tasks.length - Math.round((list.contentY + list.height) / 62); visible: below > 0; x: 124; base: 1148; color: root.c.muted; font.pixelSize: 20; text: below + " more below" }

            Item {
                id: pocket
                readonly property color ink: root.c.onAcc
                readonly property real lines: (note.contentHeight - leaf.contentY - leaf.height) / Math.max(1, note.contentHeight / Math.max(1, note.lineCount))
                x: 62; y: 1162; width: 596; height: 210
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath { strokeColor: board.part === "n" ? root.c.acc : root.c.line; strokeWidth: 5; joinStyle: ShapePath.RoundJoin; fillColor: root.light ? root.c.pink0 : root.c.stripe; PathSvg { path: "M14 0H582Q596 0 596 14V176Q596 210 562 210H34Q0 210 0 176V14Q0 0 14 0z" } }
                    ShapePath { strokeColor: "#b98a9a"; strokeWidth: 3; strokeStyle: ShapePath.DashLine; dashPattern: [4.3, 3]; capStyle: ShapePath.RoundCap; fillColor: "transparent"; PathSvg { path: "M18 16H578V176Q578 193 560 193H36Q18 193 18 176z" } }
                }
                Chip { x: 34; y: 30; part: "n" }
                Fat { x: 82; base: 60; color: pocket.ink; font.pixelSize: 32; text: "note" }
                Word { end: 520; base: 57; width: Math.min(implicitWidth, 330); color: "#7a4a5c"; font.pixelSize: 19; text: Memo.trouble || (pocket.lines > 0.5 ? Math.round(pocket.lines) + (pocket.lines < 1.5 ? " line" : " lines") + " more below" : "") }
                Flickable {
                    id: leaf
                    x: 38; y: 69; width: 524; height: 120
                    clip: true
                    contentHeight: Math.max(height, note.implicitHeight)
                    boundsBehavior: Flickable.StopAtBounds
                    BoardText {
                        id: note
                        board: root.desk
                        width: leaf.width; height: leaf.contentHeight
                        color: pocket.ink; selectionColor: root.c.acc; selectedTextColor: root.c.onAcc
                        font { family: root.t.fonts.text; pixelSize: 24; weight: Font.Medium }
                        onCursorRectangleChanged: if (writes) leaf.contentY = Math.max(0, Math.min(cursorRectangle.y, Math.max(leaf.contentY, cursorRectangle.y + cursorRectangle.height - leaf.height)))
                        cursorDelegate: Rectangle { visible: note.writes; width: 4; radius: 2; color: "#a8294d" }
                    }
                    Word { visible: !note.text && !note.writes; color: "#7a4a5c"; font.pixelSize: 24; text: "write something down" }
                }
            }
            Sewn { t: root.t; light: root.light; name: "bow-pink"; x: 590; y: 1136; width: 84; height: 59 }

            // ---- the month. The pocket under it holds the day that is chosen.
            Patch { x: 690; y: 458; width: 620; height: 560; part: "d"; tones: root.cloth.pink; WheelHandler { acceptedDevices: PointerDevice.AllDevices; onWheel: event => root.turn(event.angleDelta.y > 0 ? -1 : 1) } }
            Chip { x: 728; y: 498; part: "d" }
            Fat { x: 774; base: 532; width: 390; font { pixelSize: 40; underline: today.containsMouse } fontSizeMode: Text.HorizontalFit; minimumPixelSize: 26; text: Settings.date(board.day, "MMMM yyyy").toLowerCase()
                MouseArea { id: today; anchors.fill: parent; hoverEnabled: true; onClicked: if (board.typing === "day") board.day = new Date(); else board.pick(new Date()) } }
            Knob { x: 1176; y: 496; width: 46; height: 46; sign: "left"; onClicked: root.turn(-1) }
            Knob { x: 1230; y: 496; width: 46; height: 46; sign: "right"; onClicked: root.turn(1) }
            Repeater { model: Settings.weekdays; Word { required property string modelData; required property int index; mid: 766 + index * 78; base: 574; font.pixelSize: 20; text: modelData } }
            Repeater {
                id: days
                readonly property int weeks: Math.max(5, Math.ceil((board.month.map(one => one.inside).lastIndexOf(true) + 1) / 7))
                readonly property real row: weeks > 5 ? 41 : 50
                model: 42
                Item {
                    id: cell
                    required property int index
                    readonly property var one: board.month[index]
                    readonly property bool chosen: board.iso(one.date) === board.iso(board.day) && (!one.today || board.part === "d")
                    visible: index < 7 * days.weeks
                    x: 766 + index % 7 * 78 - 39; y: 608 + Math.floor(index / 7) * days.row - days.row / 2
                    width: 78; height: days.row
                    Rectangle { visible: !cell.one.today && (cell.chosen || over.hovered); anchors.centerIn: parent; width: 62; height: Math.min(46, days.row + 2); radius: 20; color: cell.chosen ? root.c.stripe : Qt.alpha(root.c.field, 0.6); border { width: cell.chosen ? 5 : 0; color: board.part === "d" ? root.light ? root.c.accText : root.c.acc : root.c.line } }
                    Rectangle { visible: cell.one.marked && !cell.chosen; anchors.centerIn: parent; width: 60; height: Math.min(44, days.row); radius: 20; color: root.c.field; border { width: 4; color: root.light ? root.c.accText : root.c.acc } }
                    Heart { visible: cell.one.today; x: 3; y: cell.height / 2 - 34; size: days.weeks > 5 ? 50 : 58; fill: cell.chosen ? root.c.acc : over.hovered ? root.c.raised : root.c.foam }
                    Shape {
                        visible: cell.one.tasks > 0 && !cell.one.today
                        x: 26; y: cell.height / 2 + (days.weeks > 5 ? 9 : 13)
                        width: 26; height: 14
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath { strokeColor: root.c.line; strokeWidth: 2.5; joinStyle: ShapePath.RoundJoin; fillColor: root.c.fur; PathSvg { path: "M2 13Q9 3 21 1Q18 8 24 13z" } }
                    }
                    Fat { mid: 39; base: cell.height / 2 + (cell.one.tasks > 0 && !cell.one.today ? 7 : 9); color: cell.chosen ? root.c.onAcc : root.c.fg; opacity: cell.one.inside ? 1 : 0.62; font.pixelSize: cell.one.today || days.weeks > 5 ? 23 : 25; text: cell.one.date.getDate() }
                    HoverHandler { id: over }
                    MouseArea { anchors.fill: parent; onClicked: root.choose(cell.one.date) }
                }
            }
            Item {
                id: chosen
                readonly property var tasks: board.on(board.day).filter(task => !task.done)
                readonly property bool writes: board.typing === "day"
                x: 722; y: 858; width: 556; height: 130
                Rectangle { anchors.fill: parent; radius: 26; color: root.c.foam; border { width: 5; color: root.c.line } }
                Shape {
                    x: 26 + Settings.column(board.day) * 78
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath { strokeColor: "transparent"; fillColor: root.c.foam; PathSvg { path: "M0 6V2L18 -16L36 2V6z" } }
                    ShapePath { strokeColor: root.c.line; strokeWidth: 5; joinStyle: ShapePath.RoundJoin; capStyle: ShapePath.FlatCap; fillColor: "transparent"; PathSvg { path: "M-2 2.500H1L18 -15L35 2.500H38" } }
                }
                Word { id: name; x: 28; base: 40; font { pixelSize: 24; weight: Font.DemiBold } text: Settings.date(board.day, "dddd d").toLowerCase() }
                Word { id: more; visible: chosen.tasks.length > 1; end: 528; base: 40; color: root.c.accText; font { pixelSize: 21; weight: Font.DemiBold } text: `and ${chosen.tasks.length - 1} more` }
                Word { end: more.visible ? more.x - 10 : 528; base: 40; width: Math.min(implicitWidth, end - name.x - name.width - 20); color: root.c.muted; font.pixelSize: 21; text: chosen.tasks.length ? (chosen.tasks[0].time ? Settings.time(chosen.tasks[0].when) + " " : "") + chosen.tasks[0].what : "free all day" }
                Rectangle { x: 22; y: 58; width: 512; height: 54; radius: 27; color: root.c.card; border { width: 4; color: chosen.writes ? root.c.acc : root.c.line } }
                MouseArea { x: 22; y: 58; width: 512; height: 54; cursorShape: Qt.IBeamCursor; onClicked: if (!chosen.writes) board.open(board.day) }
                Word { visible: !chosen.writes; x: 48; base: 93; color: root.c.muted; font.pixelSize: 23; text: "9:30 dentist" }
                Field { what: "day"; x: 46; y: 58; width: hint.x - 12 - x; height: 54 }
                Word { id: hint; end: 514; base: 92; color: chosen.writes && board.meant?.time ? root.c.accText : root.c.muted; font.pixelSize: 20; text: chosen.writes && board.meant?.time ? "at " + Settings.time(new Date("2026-01-01T" + board.meant.time)) : chosen.writes ? "enter adds" : "" }
            }

            // ---- the last pictures, on a washing line
            Patch { x: 690; y: 1018; width: 620; height: 392; part: "s"; WheelHandler { acceptedDevices: PointerDevice.AllDevices; onWheel: event => line.turn(event.angleDelta.y > 0 ? -2 : 2) } }
            Chip { x: 728; y: 1054; part: "s" }
            Fat { x: 774; base: 1086; font.pixelSize: 34; text: "last pictures" }
            Word { visible: board.shots.length > 0; end: board.shots.length > 2 ? 1164 : 1270; base: 1083; color: root.c.muted; font.pixelSize: 21; text: board.shots.length > 2 ? `${line.first + 1}, ${line.first + 2} of ${board.shots.length}` : "" }
            Knob { visible: board.shots.length > 2; x: 1176; y: 1052; width: 46; height: 46; sign: "left"; opacity: line.first ? 1 : 0.4; onClicked: line.turn(-2) }
            Knob { visible: board.shots.length > 2; x: 1230; y: 1052; width: 46; height: 46; sign: "right"; opacity: line.first + 2 < board.shots.length ? 1 : 0.4; onClicked: line.turn(2) }
            Shape {
                preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: root.light ? root.c.line : root.c.stripe; strokeWidth: 4; capStyle: ShapePath.RoundCap; fillColor: "transparent"; PathSvg { path: "M712 1116Q1000 1144 1290 1116" } }
            }
            Item {
                id: line
                property int seen: 0           // the first of the two while another part has the keys
                property string tip            // what the button under the pointer does
                readonly property int first: Math.max(0, Math.min(board.shots.length - 2, board.part === "s" ? 2 * Math.floor(board.at / 2) : seen))
                onFirstChanged: seen = first
                function turn(by) { const to = Math.max(0, Math.min(board.shots.length - 1, 2 * Math.floor(first / 2) + by)); if (board.part === "s") board.at = to; else seen = to }
                Repeater {
                    model: Math.min(2, board.shots.length)
                    Item {
                        id: photo
                        required property int index
                        readonly property var one: board.shots[line.first + index] ?? null
                        readonly property bool mine: !!one && board.shot === one
                        x: 730 + index * 276; y: 1136; width: 262; height: 214
                        rotation: [-2, 1.5][index]
                        transformOrigin: Item.Top
                        Rectangle { anchors.fill: parent; radius: 20; antialiasing: true; color: root.c.stripe; border { width: photo.mine ? 6 : 5; color: photo.mine ? root.light ? root.c.accText : root.c.acc : root.c.line } }
                        ClippingRectangle { x: 14; y: 14; width: 234; height: 132; radius: 12; color: root.c.field; Image { anchors.fill: parent; source: photo.one?.url ?? ""; sourceSize.width: 480; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false; mipmap: true } }
                        Rectangle { x: 12; y: 12; width: 238; height: 136; radius: 14; antialiasing: true; color: "transparent"; border { width: 4; color: root.c.stripe } }      // the edge of a turned picture is rough
                        Repeater { model: [84, 162]; Rectangle { required property int modelData; x: modelData; y: -16; width: 16; height: 42; radius: 6; antialiasing: true; color: root.c.acc; border { width: 3; color: root.c.line } } }
                        HoverHandler { id: near }
                        MouseArea { anchors.fill: parent; onClicked: { const at = line.first + photo.index; board.goTo("s"); board.at = at } onDoubleClicked: board.run() }
                        Word { visible: !tools.visible; mid: 131; base: 187; color: root.c.onAcc; font { pixelSize: 22; weight: Font.DemiBold } text: photo.one?.when ?? "" }
                        Row {
                            id: tools
                            visible: near.hovered || photo.mine
                            x: 34; y: 157; spacing: 10
                            component Tool: Knob { property string says; width: 41; height: 41; onHoveredChanged: line.tip = hovered ? says : "" }
                            Tool { sign: "copy"; says: "enter: copy it"; onClicked: Shots.copy(photo.one) }
                            Tool { sign: "pen"; says: "e: draw on it"; onClicked: Shots.drawOn(photo.one) }
                            Tool { sign: "out"; says: "o: open it"; onClicked: Shots.open(photo.one) }
                            Tool { sign: "bin"; says: "del: into the wastebasket"; onClicked: Shots.remove(photo.one) }
                        }
                    }
                }
                Word { mid: 1000; base: 1380; color: Shots.said || line.tip ? root.c.accText : root.c.muted; font { pixelSize: 20; weight: Font.DemiBold } text: Shots.said || line.tip || (board.shots.length ? "enter copies, e draws" : "") }
                Word { visible: !board.shots.length; mid: 1000; base: 1236; color: root.c.muted; font.pixelSize: 24; text: "no screenshots on the line" }
            }

            // ---- the focus: the shark grows until the time is over
            Patch { x: 1310; y: 458; width: 560; height: 300; part: "f"; tones: root.cloth.navy }
            Chip { x: 1348; y: 496; part: "f" }
            Word { id: what; x: 1394; base: 521; color: root.deep.muted; font.pixelSize: 24; text: Pomodoro.name + ":" }
            Word { x: what.x + what.width + 8; base: 521; width: 1834 - x; color: root.deep.fg; font { pixelSize: 24; weight: Font.DemiBold } text: Pomodoro.task?.what ?? Pomodoro.about }
            Halo { x: 1350; y: 626 - baselineOffset; t: root.t; c: root.c; rim: root.c.line; thick: 14; color: root.c.digit; font.pixelSize: 104; transformOrigin: Item.Left; scale: Math.min(1, 284 / implicitWidth); text: Pomodoro.time }
            Btn { x: 1652; y: 546; width: 182; on: true; sign: Pomodoro.running ? "pause" : "play"; text: Pomodoro.running ? "pause" : Pomodoro.begun ? "go on" : "start"; onClicked: { board.goTo("f"); Pomodoro.toggle() } }
            Btn { visible: Pomodoro.begun || !!Pomodoro.task; x: 1652; y: 600; width: 182; sign: Pomodoro.task ? "check" : "again"; text: Pomodoro.task ? "finish" : "reset"; onClicked: Pomodoro.task ? Pomodoro.finish() : Pomodoro.reset() }
            Shark { x: 1350; y: 676; width: 480; height: 46; t: root.t; c: root.deep; light: root.light; asleep: !Pomodoro.running; value: 1 - Pomodoro.left / Math.max(1, Pomodoro.total) }

            // ---- the song, and how loud each thing is
            Patch { x: 1310; y: 758; width: 560; height: 652; part: "v"; tones: root.cloth.sea }
            Fat { x: 1350; base: 824; width: 480; font.pixelSize: 33; text: root.player ? Media.title.toLowerCase() : "nobody sings" }
            Word { x: 1350; base: 858; width: 330; font.pixelSize: 23; text: root.player ? Media.artist.toLowerCase() || "unknown" : "play a song to see it here" }
            Word { visible: Lyrics.here || Lyrics.song && !Lyrics.allowed; end: 1830; base: 857; font { pixelSize: 20; underline: verse.containsMouse } text: Lyrics.allowed ? "hide the words" : "show the words"; MouseArea { id: verse; anchors { fill: parent; margins: -8 } hoverEnabled: true; onClicked: Settings.tell(["lyrics", Lyrics.allowed ? "off" : "on"]) } }
            Word {
                x: 1350; y: 876; width: 480
                color: root.light ? root.c.fg : "#ffd9e0"
                font { pixelSize: 25; weight: Font.DemiBold }
                wrapMode: Text.Wrap; maximumLineCount: 2
                text: Lyrics.here ? "“" + (Lyrics.line || "only the music") + (Lyrics.next ? "\n" + Lyrics.next : "") + "”" : Media.album && root.player ? "from " + Media.album.toLowerCase() : ""
            }
            Shark {
                readonly property bool known: !!root.player?.lengthSupported && root.player.length > 0
                x: 1350; y: 964; width: 480; height: 54; t: root.t; c: root.c; light: root.light
                value: known ? root.player.position / root.player.length : 0; asleep: !Media.playing; slides: known && root.player.canSeek
                onMoved: v => root.player.position = v * root.player.length
            }
            Word { x: 1350; base: 1042; font.pixelSize: 21; text: Media.time.split(" / ")[0] }
            Word { end: 1830; base: 1042; font.pixelSize: 21; text: Media.time.split(" / ")[1] ?? "" }
            Btn { x: 1346; y: 1054; width: 58; height: 50; sign: "prev"; opacity: Media.canPrevious ? 1 : 0.4; onClicked: Media.previous() }
            Btn { x: 1412; y: 1054; width: 150; height: 50; on: true; opacity: root.player ? 1 : 0.4; sign: Media.playing ? "pause" : "play"; text: "space"; onClicked: Media.toggle() }
            Btn { x: 1570; y: 1054; width: 58; height: 50; sign: "next"; opacity: Media.canNext ? 1 : 0.4; onClicked: Media.next() }
            Btn {
                readonly property var others: Mpris.players.values
                x: 1640; y: 1054; width: 194; height: 50; most: 116
                button: others.length > 1; opacity: root.player ? 1 : 0.4
                sign: "list"; text: Notifs.clean(root.player?.identity ?? "", 14).toLowerCase() || "no player"
                onClicked: Media.chosen = others[(others.indexOf(root.player) + 1) % others.length].dbusName
            }
            Shape { preferredRendererType: Shape.CurveRenderer; ShapePath { strokeColor: root.cloth.sea[2]; strokeWidth: 3; strokeStyle: ShapePath.DashLine; dashPattern: [4.3, 3]; capStyle: ShapePath.RoundCap; startX: 1340; startY: 1124; PathLine { x: 1840; y: 1124 } } }
            Chip { x: 1348; y: 1140; part: "v" }
            Word { x: 1394; base: 1166; font { pixelSize: 24; weight: Font.DemiBold } text: "loudness" }
            Word { end: 1834; base: 1165; width: Math.min(implicitWidth, 300); font { pixelSize: 22; weight: Font.DemiBold; underline: out.containsMouse } text: Audio.name(Audio.speaker).toLowerCase() + (Audio.speakers.length > 1 ? " ›" : ""); MouseArea { id: out; anchors { fill: parent; margins: -8 } enabled: Audio.speakers.length > 1; hoverEnabled: enabled; onClicked: board.output() } }
            ListView {
                id: voices
                readonly property int at: board.part === "v" ? board.at : -1
                x: 1338; y: 1182; width: 504; height: 184
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentHeight > height
                model: board.voices.length
                onAtChanged: if (at >= 0) positionViewAtIndex(at, ListView.Contain)
                delegate: Item {
                    id: voice
                    required property int index
                    readonly property var one: board.voices[index] ?? { name: "", volume: 0, muted: false }
                    readonly property real value: one.muted ? 0 : Math.min(1, one.volume)
                    width: voices.width; height: 46
                    Rectangle { visible: voices.at === voice.index; anchors { fill: parent; margins: 1 } radius: 21; color: Qt.alpha(root.c.raised, 0.75); border { width: 4; color: root.light ? root.c.accText : root.c.acc } }
                    Word { x: 14; base: 31; width: 94; font { pixelSize: 23; weight: voice.index ? Font.Medium : Font.DemiBold } text: voice.one.name }
                    Tube { x: 128; y: 13; width: 280; height: 20; value: voice.value; ink: voice.index ? root.light ? root.c.navy : "#a5c9da" : root.c.acc }
                    Heart { x: 128 + 280 * voice.value - 36; y: -11; size: 34; fill: voice.value ? root.c.stripe : root.c.calm }
                    MouseArea {
                        x: 114; width: 306; height: 46
                        preventStealing: true
                        function go(x) { board.loud(voice.one, Math.round(100 * (x - 14) / 280) / 100) }
                        onPressed: event => { board.goTo("v"); board.at = voice.index; go(event.x) }
                        onPositionChanged: event => go(event.x)
                        onWheel: event => board.loud(voice.one, voice.one.volume + (event.angleDelta.y > 0 ? 0.05 : -0.05))
                    }
                    Word { end: 492; base: 31; color: voice.one.muted ? root.light ? root.c.fg : root.c.muted : root.c.fg; font { pixelSize: 22; weight: Font.DemiBold; underline: quiet.containsMouse } text: voice.one.muted ? "off" : Math.round(100 * voice.one.volume) + " %"; MouseArea { id: quiet; anchors { fill: parent; margins: -10 } hoverEnabled: true; onClicked: board.mute(voice.one) } }
                }
            }
            Word { visible: board.voices.length < 2; x: 1352; base: 1262; font.pixelSize: 21; text: "nothing else makes a sound" }
            Word { readonly property int below: board.voices.length - Math.round((voices.contentY + voices.height) / 46); visible: below > 0; x: 1352; base: 1381; font.pixelSize: 19; text: below + " more below" }

            // ---- the busiest programs
            Patch { x: 1870; y: 458; width: 660; height: 560; part: "p" }
            Chip { x: 1908; y: 498; part: "p" }
            Fat { x: 1954; base: 532; font.pixelSize: 36; text: "busiest programs" }
            Word { end: 2490; base: 530; color: root.c.muted; font.pixelSize: 21; text: "x asks first" }
            Repeater {
                model: board.programs.length
                Item {
                    id: work
                    required property int index
                    readonly property var one: board.programs[index] ?? null
                    readonly property bool mine: board.part === "p" && board.at === index
                    readonly property bool much: (one?.cpu ?? 0) > 50
                    visible: !!one
                    x: 1900; y: 558 + 86 * index; width: 600; height: 76
                    Rectangle { anchors.fill: parent; radius: 30; color: work.mine || work.much || row.containsMouse ? root.c.raised : root.c.card; border { width: work.mine ? 5 : 4; color: work.mine ? root.c.acc : root.c.line } }
                    MouseArea { id: row; anchors.fill: parent; hoverEnabled: true; onClicked: { board.goTo("p"); board.at = work.index } onDoubleClicked: board.run() }
                    Toy { x: 12; y: 7; width: 62; t: root.t; c: root.c; app: work.one ?? { name: "", emblem: "", icon: "" } }
                    Word { x: 90; base: 34; width: Math.min(implicitWidth, 226); font { pixelSize: 26; weight: Font.DemiBold; underline: go.containsMouse } text: work.one?.name ?? ""; MouseArea { id: go; anchors.fill: parent; enabled: (work.one?.windows.length ?? 0) > 0; hoverEnabled: enabled; cursorShape: Qt.PointingHandCursor; onClicked: Busiest.show(work.one) } }
                    Tube { x: 90; y: 46; width: 224; height: 16; value: (work.one?.cpu ?? 0) / 100; ink: work.much ? root.c.acc : root.c.fur }
                    Fat { end: 408; base: 48; color: work.much ? root.c.accText : root.c.fg; font.pixelSize: 27; text: Math.round(work.one?.cpu ?? 0) + " %" }
                    Word { end: 512; base: 47; color: root.c.muted; text: (work.one?.memory ?? 0).toFixed(1) + " gb" }
                    Knob { x: 534; y: 15; width: 46; height: 46; sign: "x"; onClicked: { board.goTo("p"); board.at = work.index; Busiest.ask(work.one) } }
                }
            }
            Word { visible: !board.programs.length; x: 1914; base: 610; font.pixelSize: 26; text: "looking who is busy" }

            // ---- the switches: a piece of sea each, a fin comes up where one is on. A right click opens its list.
            Patch { x: 1870; y: 1018; width: 660; height: 392; tones: root.cloth.water }
            Repeater {
                model: 8
                Item {
                    id: at
                    required property int index
                    readonly property var one: board.switches[index]
                    x: 1898 + index % 4 * 152; y: 1038 + (index >> 2) * 175
                    opacity: one.here ? 1 : 0.45
                    Fin {
                        scale: 0.93; transformOrigin: Item.TopLeft
                        t: root.t; c: root.c; one: at.one
                        sign: ({ vpn: "lock", quiet: "hush", night: "moon", light: "sun", awake: "eye", power: "flash" })[at.one.name] ?? at.one.name
                        enabled: at.one.here
                        onClicked: at.one.press()
                    }
                    MouseArea { width: 149; height: 173; acceptedButtons: Qt.RightButton; onClicked: at.one.more() }
                    Chip { x: 6; y: 10; width: 30; height: 30; text: at.index + 1; onClicked: at.one.press() }
                }
            }

            // ---- over everything: the question, away from what was clicked, and the keys
            Item {
                id: asks
                readonly property var q: board.question ?? { title: "", line: "", no: "", yes: "" }
                visible: !!board.question
                anchors.fill: parent; z: 10
                Rectangle { x: -all.x / root.fits; y: -all.y / root.fits; width: root.wide / root.fits; height: root.high / root.fits; color: Qt.alpha(root.c.drop, 0.6); MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: board.answer(false) } }
                Cushion {
                    x: 940; y: 580; width: 680; height: 250; c: root.c; pink: true; stops: true
                    Sewn { t: root.t; light: root.light; name: "whale"; x: 530; y: -40; width: 124; height: 120 }
                    Fat { x: 48; base: 86; width: 480; font.pixelSize: 42; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 24; text: asks.q.title }
                    Word { x: 48; base: 134; width: 590; font.pixelSize: 23; text: asks.q.line }
                    Row {
                        x: 46; y: 164; spacing: 14
                        Btn { on: !board.sure; text: asks.q.no; onClicked: board.answer(false) }
                        Btn { on: board.sure; text: asks.q.yes; onClicked: board.answer(true) }
                    }
                }
            }
            Item {
                visible: board.help
                anchors.fill: parent; z: 11
                Rectangle { x: -all.x / root.fits; y: -all.y / root.fits; width: root.wide / root.fits; height: root.high / root.fits; color: Qt.alpha(root.c.drop, 0.7); MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: board.help = false } }
                Cushion {
                    x: 760; y: 420; width: 1040; height: 620; c: root.c
                    Sewn { t: root.t; light: root.light; name: "whale"; x: 850; y: -60; width: 150; height: 145 }
                    Fat { x: 64; base: 92; font.pixelSize: 46; text: "keys" }
                    Word { x: 190; base: 90; color: root.c.muted; text: "any key closes this" }
                    Repeater {
                        model: board.keys
                        Item {
                            id: rule
                            required property var modelData
                            required property int index
                            x: 64 + 470 * (index >> 3); y: 132 + 54 * (index & 7)
                            Chip { text: rule.modelData[0] }
                            Word { x: 124; base: 26; width: 330; font.pixelSize: 23; text: rule.modelData[1] }
                        }
                    }
                }
            }
        }
    }
}
