import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import "pages.js" as Pages
import "room.js" as Room
import "skin.js" as Skin

// A room with a bent wall and a girl who listens to music. Without windows the time stands on the wall behind her and the panels
// lie along the bend, see room.js; with windows it is the ground they stand on, with a pinned note over each tiled one. The
// notes hang in the gutter, below the windows, so they cover nothing.
PanelWindow {
    id: root
    required property var t
    required property var modelData
    readonly property var s: Skin.of(t, Look.light)
    readonly property bool shown: Windows.bare.includes(modelData?.name)
    readonly property bool ready: wall.status !== Image.Loading && her.status !== Image.Loading && hung.status !== Image.Loading

    readonly property var monitor: Hyprland.monitors.values.find(m => m.name === modelData?.name) ?? null
    readonly property var space: monitor?.activeWorkspace ?? null
    readonly property int page: Windows.teams.findIndex(team => team.id === Windows.idOf(space))
    readonly property var letters: Pages.slots(Windows.teams, Windows.current, Windows.front)

    readonly property var today: new Date(clock.date.getFullYear(), clock.date.getMonth(), clock.date.getDate())
    readonly property var english: Qt.locale("en_US")
    function day(date) { return new Date(date.getFullYear(), date.getMonth(), date.getDate()) }
    function daysTo(date) { return Math.round((day(date) - today) / 86400000) }
    // ISO 8601: the week belongs to the year of its Thursday.
    readonly property int week: {
        const thursday = new Date(today);
        thursday.setDate(today.getDate() + 3 - (today.getDay() + 6) % 7);
        return 1 + Math.floor(Math.round((thursday - new Date(thursday.getFullYear(), 0, 1)) / 86400000) / 7);
    }

    screen: modelData
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "aryshell-desktop"
    // For the two fields to type in. It gets the keys with a click.
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: s.bg

    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.shown }
    // For the checks.
    IpcHandler {
        target: "desktop"
        enabled: Quickshell.env("ARYSHELL_BENCH") === "1" && root.modelData === Quickshell.screens[0]
        function state(): string {
            return JSON.stringify({ shown: root.shown, weather: outside.text, next: Todo.next?.what ?? "", todo: jobs.shown.map(task => task.what), adding: jobs.adding, song: music.title, month: month.turn, playing: Media.playing, time: Media.time,
                games: Games.counts, cpu: Stats.cpu, peak: Math.max(...Media.peaks), tabs: tabs.model.values.map(w => [Pages.LETTERS[root.letters.indexOf(w)] ?? "", w.lastIpcObject.class]) });
        }
        function size(panel: string): string { const card = ({ todo: jobs, weather: sky, month: dates, song: music, machine })[panel]; return JSON.stringify([card.wide, card.tall, card.step ?? card.shift ?? 0]) }
        // Where a point of a panel is on the screen.
        function spot(panel: string, x: real, y: real): string {
            const at = ({ todo: jobs, weather: sky, month: dates, song: music, machine })[panel].at(x, y);
            return Math.round(at.x) + "," + Math.round(at.y);
        }
        // How far each time of the day reaches on a screen of this size: [left, top, right, bottom] of the hours and of the minutes, in px.
        function reach(w: real, h: real, half: string): string {
            const plan = Room.plan(w, h), wall = { x: Room.X, y: Room.Y }, out = {};
            for (const text of [...Array(60).keys()].map(n => String(n).padStart(2, "0"))) for (const [from, words] of [["hours", half ? String(Number(text)) : text], ["minutes", text]]) {
                const all = [].concat(...Room.time(plan, wall, words, from, half).map(part => [].concat(...part.lines)));
                out[from + words] = [Math.min(...all.map(p => p[0])), Math.min(...all.map(p => p[1])), Math.max(...all.map(p => p[0])), Math.max(...all.map(p => p[1]))]
                    .map((n, i) => Math.round((i % 2 ? n : n - Room.X) * plan.k + (i % 2 ? 0 : w / 2)));
            }
            return JSON.stringify(out);
        }
    }

    // hypr.lua says when a window has another size or place.
    Connections {
        target: Hyprland
        function onRawEvent(event) { if (event.name === "custom" && event.data === "aryshell panels") Hyprland.refreshToplevels() }
    }
    Component.onCompleted: Hyprland.refreshToplevels()

    // ---- the room. Behind windows it is darker, so that they stand out.
    readonly property var plan: Room.plan(width, height)
    readonly property string picture: Look.picture(t.id)
    // The room is a set: this picture, one for the day and the girl cut out of both. Any other picture hangs there alone.
    readonly property bool staged: picture.endsWith("/room.jpg")
    readonly property string folder: picture.replace(/[^/]+$/, "")
    readonly property bool furnished: staged && wall.status !== Image.Error
    Item {
        id: scene
        x: (root.width - 2560 * scale) / 2
        width: 2560; height: 1440
        scale: root.plan.k
        transformOrigin: Item.TopLeft
        // A wide screen or an upright one shows more than there is: the wall goes on as its own mirror image.
        Repeater {
            model: !root.furnished ? [] : [[-1, 0], [1, 0], [0, 1], [-1, 1], [1, 1]].filter(at => (!at[0] || root.plan.W > 2560) && (!at[1] || root.plan.H > 1440.5))
            Image {
                required property var modelData
                x: 2560 * modelData[0]; y: 1440 * modelData[1]
                width: 2560; height: 1440
                source: wall.source; sourceSize: wall.sourceSize; asynchronous: true
                mirror: modelData[0]; mirrorVertically: modelData[1]
            }
        }
        // Somebody's picture, see wallpapers/others/README.md.
        Image {
            id: wall
            anchors.fill: parent
            source: root.staged ? root.folder + (Look.light ? "light/" : "") + "room.jpg" : ""
            sourceSize.width: Math.min(2560, Math.ceil(2560 * scene.scale * Screen.devicePixelRatio))
            asynchronous: true
        }
        Loader { active: !root.furnished && hung.status !== Image.Ready; sourceComponent: Bare { s: root.s; plan: root.plan } }
    }
    // One of the owner's own, printed: its white is the paper's.
    Image {
        id: hung
        visible: status === Image.Ready
        anchors.fill: parent
        source: root.staged ? "" : root.picture
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize: Qt.size(root.width, root.height)
        layer { enabled: visible; effect: MultiEffect { colorization: 1; colorizationColor: root.s.print } }
    }
    Rectangle { visible: !root.shown; anchors.fill: parent; color: Look.light ? root.s.bg : "#0a0a0a"; opacity: Look.light ? 0.5 : 0.35 }

    Repeater {
        id: tabs
        model: ScriptModel {
            values: {
                if (root.shown) return [];
                const all = (Windows.teams[root.page]?.windows ?? []).filter(w => w.lastIpcObject.at), big = all.filter(w => w.lastIpcObject.fullscreen);
                // A maximised window hides the others; 2 is fullscreen, over this too.
                return (big.length ? big.filter(w => w.lastIpcObject.fullscreen === 1) : all).filter(w => !w.lastIpcObject.floating);
            }
        }
        CaptionTab {
            required property var modelData
            readonly property var box: modelData.lastIpcObject
            s: root.s
            w: modelData
            front: modelData === Windows.front
            letter: Pages.LETTERS[root.letters.indexOf(modelData)] ?? ""
            x: box.at[0] - root.modelData.x + 18
            y: box.at[1] - root.modelData.y - 4 - 30
            most: box.size[0] - 44
        }
    }

    // Turned text stays sharp only when its curves are drawn.
    component Hand: Text {
        color: root.s.fg
        textFormat: Text.PlainText
        elide: Text.ElideRight
        renderType: Text.CurveRendering
        font { family: root.s.hand; pixelSize: 22 }
    }
    component Num: Hand { font { family: root.s.mono; pixelSize: 17; bold: true } }
    component Sky: Shape {
        id: sky
        property string name
        property color ink
        width: 28; height: 28
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            scale: Qt.size(sky.width / 24, sky.height / 24)
            fillColor: sky.ink; strokeColor: "transparent"; strokeWidth: -1
            PathSvg { path: Pages.SKY[sky.name] ?? "" }
        }
    }
    component Meter: Item {
        id: meter
        property string label
        property real level            // 0 to 1, NaN for unknown
        property string value
        property string unit
        property bool spot: false
        width: parent.width; height: machine.step
        readonly property real part: Math.max(0, Math.min(1, level || 0))
        Num { anchors.verticalCenter: parent.verticalCenter; text: meter.label }
        Rectangle {
            x: 60; width: parent.width - 264; height: 16
            anchors.verticalCenter: parent.verticalCenter
            radius: 8; antialiasing: true
            color: root.s.fg
            Rectangle { anchors { fill: parent; margins: 3 } radius: 5; antialiasing: true; color: root.s.panel }
            Rectangle {
                readonly property int edge: meter.spot ? 3 : 0
                x: edge; y: edge
                width: meter.part ? Math.max(height, (parent.width - 2 * edge) * meter.part) : 0; height: 16 - 2 * edge
                radius: height / 2; antialiasing: true
                color: meter.spot ? root.s.acc : root.s.fg
            }
        }
        Num { x: parent.width - 196; width: 132; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; text: meter.value }
        Num { x: parent.width - 52; width: 52; anchors.verticalCenter: parent.verticalCenter; color: root.s.hush; font.bold: false; text: meter.unit }
    }

    Item {
        id: page
        visible: root.shown
        x: scene.x
        width: 2560; height: 1440
        scale: scene.scale
        transformOrigin: Item.TopLeft

        // ---- the time, on the wall. One from another theme cannot bend and gets a panel of its own beside her.
        Card { id: plate; visible: time.guest && Look.shows("clock"); s: root.s; place: { const at = root.plan.clock; return [at.top + 40, at.foot, at.hours[0], at.hours[1], root.plan.q] } }
        Part {
            id: time
            readonly property var room: root.plan        // Clock.qml looks for it here
            readonly property bool guest: theme !== root.t.id
            // In the middle of its panel, as large as it is.
            readonly property var corner: Room.beside(plate.place[0], plate.middle, -(object?.implicitWidth ?? 0) * (object?.scale ?? 1) / 2, (plate.tall * plate.place[4] - (object?.implicitHeight ?? 0) * (object?.scale ?? 1)) / 2)
            name: "Clock"; fit: true
            visible: Look.shows("clock")
            x: guest ? corner[0] : 0; y: guest ? corner[1] : 0
            width: guest ? plate.wide * plate.place[4] - 60 : 2560; height: guest ? plate.tall * plate.place[4] - 70 : 760
            rotation: guest ? -plate.middle : 0
            transformOrigin: Item.TopLeft
        }
        Image {
            id: her
            visible: root.furnished
            x: 820; y: 120
            width: 840; height: 620
            source: root.staged ? root.folder + (Look.light ? "her/light.png" : "her/dark.png") : ""
            sourceSize.width: Math.min(840, Math.ceil(840 * page.scale * Screen.devicePixelRatio))
            asynchronous: true
        }

        // ---- to do
        Card {
            id: jobs
            property bool adding: false
            property var held: []            // ticked here: they keep their place until the pointer has left
            readonly property var open: Todo.all.filter(task => !task.done)
            readonly property var shown: {
                const done = Todo.every.filter(task => task.done).reverse(), kept = done.filter(task => held.includes(task.text));
                const some = [...kept, ...open].slice(0, 4), rest = done.filter(task => !kept.includes(task));
                return [...some, ...rest.slice(0, Math.min(2, 4 - some.length))].sort((a, b) => a.at - b.at);
            }
            readonly property int more: open.length - shown.filter(task => !task.done).length
            // When it is due, in a few letters: ["today 18:00", true] is marked.
            function due(task) {
                if (!task.when) return ["", false];
                const days = root.daysTo(task.when), at = task.time ? " " + Settings.time(task.when) : "";
                if (days === 0) return ["today" + at, true];
                if (days < 0) return ["since " + Settings.date(task.when, "d MMM").toLowerCase(), true];
                return [days === 1 ? "tomorrow" + at : days < 7 ? Settings.date(task.when, "ddd d").toLowerCase() : Settings.date(task.when, "d MMM").toLowerCase(), false];
            }
            visible: Look.shows("todo")
            s: root.s
            paper: true
            place: root.plan.cards.todo
            need: 267
            readonly property real step: 52 + spare / 5
            HoverHandler { onHoveredChanged: if (!hovered) jobs.held = [] }
            Column {
                x: 32; y: 26
                width: jobs.wide - 65
                Repeater {
                    model: jobs.shown
                    MouseArea {
                        id: job
                        required property var modelData
                        readonly property var due: jobs.due(modelData)
                        width: parent.width; height: jobs.step
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (modelData.done) return Todo.untick(modelData);
                            jobs.held = [...jobs.held, modelData.text];
                            Todo.tick(modelData);
                        }
                        Rectangle { y: (parent.height - 26) / 2; width: 26; height: 26; radius: 3; antialiasing: true; color: job.modelData.done ? root.s.acc : job.containsMouse ? "#c9c6bb" : "transparent"; border { width: 3; color: "#0a0a0a" } }
                        Hand {
                            x: 42
                            width: parent.width - x - (term.text ? term.width + 24 : 0); height: parent.height - 2
                            verticalAlignment: Text.AlignVCenter
                            color: job.modelData.done ? "#66645d" : "#0a0a0a"
                            font { pixelSize: 29; strikeout: job.modelData.done }
                            fontSizeMode: Text.HorizontalFit
                            minimumPixelSize: 22
                            text: job.modelData.what
                        }
                        Rectangle { visible: job.due[1] && !job.modelData.done; anchors { fill: term; margins: -8 } antialiasing: true; color: root.s.acc }
                        Num { id: term; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } color: job.modelData.done ? "#66645d" : "#0a0a0a"; font.pixelSize: 18; text: job.due[0] }
                        Rectangle { y: parent.height - 2; width: parent.width; height: 2; antialiasing: true; color: "#b9b6ab" }
                    }
                }
                Hand { visible: !jobs.shown.length; height: jobs.step; verticalAlignment: Text.AlignVCenter; color: "#0a0a0a"; font.pixelSize: 29; text: "nothing to do" }
            }
            // The last line of the paper: click it and write.
            MouseArea {
                visible: !jobs.adding
                x: 26; y: 26 + jobs.step * Math.max(1, jobs.shown.length)
                width: 220; height: 34
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: { jobs.adding = true; words.forceActiveFocus() }
                Num { x: 9; anchors.verticalCenter: parent.verticalCenter; color: parent.containsMouse ? "#0a0a0a" : "#5c5a54"; font.underline: parent.containsMouse; text: "+  add a task" }
            }
            MouseArea {
                visible: !jobs.adding && jobs.more > 0
                x: jobs.wide - 33 - width; y: 26 + jobs.step * 4
                width: rest.implicitWidth + 20; height: 34
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Busy.toggle("dashboard")
                Num { id: rest; anchors.centerIn: parent; color: parent.containsMouse ? "#0a0a0a" : "#5c5a54"; font.underline: parent.containsMouse; text: jobs.more + " more" }
            }
            Rectangle {
                visible: jobs.adding
                x: 26; y: 26 + jobs.step * Math.max(1, jobs.shown.length)
                width: jobs.wide - 52; height: 36
                antialiasing: true
                color: root.s.acc
                TextInput {
                    id: words
                    x: 14
                    width: parent.width - 28 - (read.text ? read.width + 16 : 0); height: parent.height
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    maximumLength: 200
                    color: "#0a0a0a"; selectionColor: "#0a0a0a"; selectedTextColor: root.s.acc
                    font { family: root.s.hand; pixelSize: 22 }
                    onAccepted: if (Todo.add(text)) clear()
                    Keys.onEscapePressed: { clear(); focus = false }
                    onActiveFocusChanged: if (!activeFocus) jobs.adding = false
                    Hand { visible: !parent.text; anchors.fill: parent; verticalAlignment: Text.AlignVCenter; color: "#3f4a12"; text: "tomorrow 9:30 dentist" }
                }
                Num {
                    id: read
                    readonly property var task: words.text ? Todo.read(words.text) : null
                    anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                    color: "#0a0a0a"
                    text: !task?.day ? "" : jobs.due({ when: new Date(task.day + "T" + (task.time || "23:59")), time: task.time })[0]
                }
            }
        }

        // ---- the weather
        Card {
            id: sky
            readonly property var now: Weather.now?.current ?? null
            readonly property bool told: !!now && !town.open       // the field for another town takes the whole panel
            // After sunset the clear sky has a moon.
            function drawing(code, date) {
                const days = Weather.now?.daily, dark = days && (date < new Date(days.sunrise[0]) || date > new Date(days.sunset[0]) && !(days.sunrise[1] && date > new Date(days.sunrise[1])));
                return code < 2 ? dark ? "moon" : "sun" : code < 4 ? "cloud" : code < 50 ? "fog" : code < 68 || code > 79 && code < 83 ? "rain" : code < 90 ? "snow" : "thunder";
            }
            visible: Look.shows("weather")
            z: town.open ? 1 : 0
            s: root.s
            place: root.plan.cards.weather
            need: 262
            readonly property real shift: spare / 2
            readonly property bool slim: wide < 280        // the words have no room beside the number
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: town.open = true }
            Hand {
                id: degrees
                visible: sky.told
                x: 20; y: sky.shift + (sky.slim ? 0 : 30) + (94 - height) / 2
                width: Math.min(implicitWidth, sky.wide * 0.46)
                font.pixelSize: 118
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 60
                elide: Text.ElideNone
                text: sky.now ? Math.round(sky.now.temperature_2m) + "°" : ""
            }
            Hand { id: outside; visible: sky.told; x: sky.slim ? 22 : degrees.x + degrees.width + 14; y: sky.shift + (sky.slim ? 98 : 66); width: sky.wide - x - 14; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 17; text: sky.now ? Weather.name(sky.now.weather_code) : "" }
            Hand { visible: sky.told && !sky.slim; x: outside.x; y: sky.shift + 93; width: outside.width; color: root.s.hush; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 17; text: sky.now ? `wind ${Math.round(sky.now.wind_speed_10m)} km/h` : "" }
            Row {
                x: 18; y: sky.shift + 142
                visible: sky.told
                Repeater {
                    model: Weather.hours.slice(0, sky.wide > 420 ? 6 : 5)
                    Column {
                        id: later
                        required property var modelData
                        required property int index
                        // The first one that is wet stands out.
                        readonly property color ink: index === Weather.hours.findIndex(hour => hour.code > 50) ? root.s.accText : root.s.fg
                        width: (sky.wide - 40) / (sky.wide > 420 ? 6 : 5)
                        spacing: 5
                        Num { width: parent.width; horizontalAlignment: Text.AlignHCenter; color: later.ink; text: later.modelData.at }
                        Sky { x: (parent.width - 28) / 2; ink: later.ink; name: sky.drawing(later.modelData.code, new Date(clock.date.getTime() + 3600000 * (later.index + 1))) }
                        Num { width: parent.width; horizontalAlignment: Text.AlignHCenter; color: later.ink; text: later.modelData.warm }
                    }
                }
            }
            // Without a town the panel says how far the year has got.
            Hand { visible: !sky.now && !town.open; x: 24; y: 74; width: sky.wide - 40; font.pixelSize: 27; text: clock.date.toLocaleDateString(root.english, "dddd").toLowerCase() }
            Hand {
                readonly property int days: Math.round((new Date(root.today.getFullYear() + 1, 0, 1) - root.today) / 86400000)
                visible: !sky.now && !town.open
                x: 24; y: 112
                width: sky.wide - 40
                wrapMode: Text.Wrap
                maximumLineCount: 3
                color: root.s.hush
                text: Weather.place ? "no weather yet, trying again" : days === 1 ? "the last day of the year" : days + " days left in the year"
            }
            Town { id: town; visible: open || !Weather.place; x: 18; y: 16; z: 2; width: Math.min(440, sky.wide - 36); size: 20; t: root.t; family: root.s.hand; ink: root.s.fg; faint: root.s.hush; ground: root.s.panel; accent: root.s.accText }
        }

        // ---- the month
        Card {
            id: dates
            visible: Look.shows("month")
            s: root.s
            place: root.plan.cards.month
            need: 264
            Hand {
                x: 24; y: 18
                width: dates.wide - 48 - 76
                height: 32
                verticalAlignment: Text.AlignVCenter
                font.pixelSize: 27
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 18
                text: month.plan || (month.turn ? month.name : Settings.date(clock.date, dates.wide < 280 ? "d MMMM" : "dddd d MMMM").toLowerCase())
                MouseArea { anchors.fill: parent; enabled: month.turn; cursorShape: Qt.PointingHandCursor; onClicked: month.turn = 0 }
            }
            Repeater {
                model: [-1, 1]
                MouseArea {
                    id: arrow
                    required property int modelData
                    x: dates.wide - (modelData < 0 ? 92 : 56); y: 16
                    width: 36; height: 36
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: month.turn += modelData
                    Shape {
                        anchors.centerIn: parent
                        width: 14; height: 20
                        rotation: arrow.modelData < 0 ? 180 : 0
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath { fillColor: "transparent"; strokeColor: arrow.containsMouse ? root.s.accText : root.s.fg; strokeWidth: 4; joinStyle: ShapePath.MiterJoin; capStyle: ShapePath.FlatCap; PathSvg { path: "M2 1L12 10L2 19" } }
                    }
                }
            }
            Month { id: month; x: 18; y: 54; width: dates.wide - 36; row: Math.min(30, 200 / (1 + weeks)) + dates.spare / 7; size: 17; ahead: true; s: root.s }
        }

        // ---- the song. Its words when somebody knows them, else its name.
        Card {
            id: music
            readonly property string title: Media.title.toLowerCase() || "nothing playing"
            readonly property bool sung: Lyrics.here && !!Lyrics.line
            readonly property real part: Media.player?.lengthSupported && Media.player.length > 0 ? Math.max(0, Math.min(1, Media.player.position / Media.player.length)) : 0
            visible: Look.shows("music")
            s: root.s
            place: root.plan.cards.song
            need: 267
            readonly property real shift: spare / 2
            // Silence has a sound of its own in manga.
            Shape {
                visible: !Media.player
                x: music.wide - 300; y: music.tall - 50
                preferredRendererType: Shape.CurveRenderer
                ShapePath { fillColor: root.s.hush; strokeColor: "transparent"; strokeWidth: -1; PathSvg { path: Pages.HUSH } }
            }
            Hand {
                id: line
                x: 34; y: music.shift + 24
                width: music.wide - 78; height: 88
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.Wrap
                maximumLineCount: 2
                lineHeightMode: Text.FixedHeight; lineHeight: 1.12 * font.pixelSize
                // As large as two lines allow, then cut.
                font.pixelSize: whole.advanceWidth < width ? 38 : Math.max(25, Math.min(38, 38 * 1.8 * width / whole.advanceWidth))
                readonly property string said: music.sung ? Lyrics.line : music.title
                readonly property int comma: said.indexOf(", ")
                // A comma near the middle is the better place to break.
                text: whole.advanceWidth > width && whole.advanceWidth < 1.5 * width && Math.abs(comma / said.length - 0.5) < 0.15 ? said.slice(0, comma + 1) + "\n" + said.slice(comma + 2) : said
                onSaidChanged: if (music.sung && root.shown && Look.motion !== "none") say.restart()
                TextMetrics { id: whole; font { family: root.s.hand; pixelSize: 38 } text: line.said }
                NumberAnimation { id: say; target: line; property: "opacity"; from: 0.2; to: 1; duration: 160 }
            }
            Hand { x: 34; y: music.shift + 116; width: line.width; color: root.s.hush; text: !Media.player ? "play a song and it shows up here" : music.sung ? Lyrics.next : [Media.artist, Media.album].filter(part => part).join(" · ") }
            // How far it is. The last bars before that place are what was just heard.
            MouseArea {
                id: wave
                readonly property int count: Math.max(0, Math.floor((music.wide - 90) / 8))
                readonly property int at: Math.round(count * music.part)
                visible: !!Media.player
                x: 34; y: music.shift + 156
                width: 8 * count; height: 46
                enabled: !!Media.player?.canSeek && Media.player.lengthSupported
                cursorShape: Qt.PointingHandCursor
                onClicked: event => Media.player.position = Media.player.length * event.x / width
                Repeater {
                    model: wave.count
                    Rectangle {
                        required property int index
                        readonly property int ago: wave.at - 1 - index
                        // The rest of the song is not known, so it gets a drawing.
                        readonly property real drawn: 0.16 + 0.84 * Math.abs(Math.sin(index * 0.9) * Math.sin(index * 0.23 + 1) + 0.35 * Math.sin(index * 2.7)) / 1.35
                        readonly property real level: Media.playing && ago >= 0 && ago < 24 ? Math.max(0.5 * drawn, Media.peaks[23 - ago]) : drawn
                        x: 8 * index
                        anchors.verticalCenter: parent.verticalCenter
                        width: 5; height: 4 + 40 * level
                        antialiasing: true
                        color: index < wave.at ? root.s.accText : root.s.fg
                    }
                }
            }
            Row {
                x: 26; y: music.shift + 208
                visible: !!Media.player
                Repeater {
                    model: [["previous", Media.canPrevious], [Media.playing ? "pause" : "play", Media.player?.canTogglePlaying], ["next", Media.canNext]]
                    MouseArea {
                        id: press
                        required property var modelData
                        width: 42; height: 42
                        enabled: !!modelData[1]
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: modelData[0] === "previous" ? Media.previous() : modelData[0] === "next" ? Media.next() : Media.toggle()
                        Glyph { anchors.centerIn: parent; name: press.modelData[0]; full: true; ink: !press.enabled ? root.s.hush : press.containsMouse ? root.s.accText : root.s.fg; width: 27; height: 27 }
                    }
                }
            }
            Num { visible: !!Media.player; x: 172; y: music.shift + 208; width: music.wide - x - 60 - spent.implicitWidth; height: 42; verticalAlignment: Text.AlignVCenter; text: music.sung ? music.title : Media.playing ? "" : "paused" }
            Num { id: spent; anchors { right: parent.right; rightMargin: 44 } y: music.shift + 208; height: 42; verticalAlignment: Text.AlignVCenter; text: Media.time.replace(/\b0(?=\d:)/g, "") }
        }
        // what others hear of her headphones
        Repeater {
            model: root.furnished && Media.playing && Look.shows("music") ? [[1540, 1010, -14, 0.84], [1560, 1240, -10, 0.6]] : []
            Shape {
                required property var modelData
                x: modelData[0]; y: modelData[1]
                scale: modelData[3]; rotation: modelData[2]
                transformOrigin: Item.TopLeft
                preferredRendererType: Shape.CurveRenderer
                ShapePath { fillColor: root.s.sheet; strokeColor: root.s.sheet; strokeWidth: 20; joinStyle: ShapePath.RoundJoin; PathSvg { path: Pages.HISS } }
                ShapePath { fillColor: "#0a0a0a"; strokeColor: "#0a0a0a"; strokeWidth: 5; joinStyle: ShapePath.RoundJoin; PathSvg { path: Pages.HISS } }
            }
        }

        // ---- the machine and the shelf
        Card {
            id: machine
            readonly property bool both: Look.shows("system") && Look.shows("games")
            readonly property bool beside: both && wide > 600        // else the shelf is one line under the numbers
            visible: Look.shows("system") || Look.shows("games")
            s: root.s
            place: root.plan.cards.machine
            need: 250
            readonly property real step: 37 + (both && !beside ? Math.max(0, spare - 40) : spare) / 7
            Column {
                visible: Look.shows("system")
                x: 28; y: 24
                width: machine.wide - 56 - (machine.beside ? 192 : 0)
                Meter { label: "cpu"; level: Stats.cpu / 100; value: isNaN(Stats.cpu) ? "–" : Math.round(Stats.cpu) + "%"; unit: isNaN(Stats.cpuHeat) ? "" : Math.round(Stats.cpuHeat) + "°" }
                Meter { label: "gpu"; level: Stats.gpu / 100; value: isNaN(Stats.gpu) ? "–" : Math.round(Stats.gpu) + "%"; unit: isNaN(Stats.gpuHeat) ? "" : Math.round(Stats.gpuHeat) + "°" }
                Meter { label: "mem"; level: Stats.memory / Stats.memoryAll; value: `${Stats.memory.toFixed(1)} of ${Math.floor(Stats.memoryAll)}`; unit: "gb" }
                Meter {
                    readonly property real by: Stats.diskAll >= 1000 ? 1000 : 1
                    label: "disk"; spot: true; level: Stats.disk / Stats.diskAll
                    value: by > 1 ? `${(Stats.disk / by).toFixed(1)} of ${(Stats.diskAll / by).toFixed(1)}` : `${Math.round(Stats.disk)} of ${Math.round(Stats.diskAll)}`; unit: by > 1 ? "tb" : "gb"
                }
                // Full is the fastest it has been since the shell started: nobody knows what the line can do.
                Meter {
                    property real most: 1
                    readonly property real now: Net.online ? Number(Net.rate) : 0
                    onNowChanged: most = Math.max(most, now)
                    label: "net"; level: now / most; value: Net.online ? `↓ ${now.toFixed(1)} ↑ ${Number(Net.up).toFixed(1)}` : "off"; unit: Net.online ? "mb/s" : ""
                }
            }
            MouseArea {
                id: shelf
                readonly property var games: Games.list.slice(0, 5)
                visible: Look.shows("games")
                x: machine.beside ? machine.wide - 188 : 28; y: machine.both && !machine.beside ? 30 + 5 * machine.step : 20
                width: machine.wide - x - 20; height: machine.tall - y - 10
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                enabled: Games.all > 0
                onClicked: Hyprland.dispatch('hl.dsp.event("aryshell command play")')
                Hand { font.pixelSize: 27; color: shelf.containsMouse ? root.s.accText : root.s.fg; text: Games.all ? "shelf · " + Games.all : machine.beside || !machine.both ? "shelf" : "shelf · empty" }
                Column {
                    visible: machine.beside || !machine.both
                    y: 40
                    width: parent.width
                    Repeater { model: shelf.games; Hand { required property var modelData; width: shelf.width; height: 33; verticalAlignment: Text.AlignVCenter; font.pixelSize: 21; color: root.s.hush; text: modelData.name.toLowerCase() } }
                    Hand { visible: !Games.all; width: parent.width; wrapMode: Text.Wrap; color: root.s.hush; text: "empty.\nno games\ninstalled." }
                }
            }
        }
    }
}
