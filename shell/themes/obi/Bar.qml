import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import qs.core
import qs.services
import "Words.js" as Words

// The obi, the paper band around the book. On an empty page it is tall and carries the blurbs; with a window on the
// screen, a floating one too, it is a strip of 42. Windows only ever leave room for the strip (`zone` in theme.json), so they never move.
Item {
    id: root
    required property var t
    property var bar: null                // its window, for what it opens
    readonly property color ink: t.dark.onObi
    readonly property color acid: t.dark.obi
    // The open jacket brings a tall band of its own, so this one folds under it. So it does under the contents and the index.
    readonly property bool bare: !!bar && Windows.empty.includes(bar.screen?.name) && !(Busy.sheet === "dashboard" && Busy.sheetScreen === bar.screen.name)
        && !((turning || Command.open) && Hyprland.focusedMonitor?.name === bar.screen?.name)
    // Down with a cut, so it is never on top of a new window. Up again in a short move: the screen is empty then.
    property real open: bare ? 1 : 0
    Behavior on open { enabled: root.bare && root.visible && Look.motion === "full"; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

    // Hyprland still names the last window after a switch to an empty workspace.
    readonly property var front: Windows.frontOn(bar?.screen?.name)
    property bool turning: false          // the contents are open

    // What gives way when all of it does not fit: 1, only the page you are on has a name, and the song and the signs get
    // narrower; 2, no names; 3, the song is not there. The title takes what is left. Only widths that the answer does not change.
    readonly property int level: bar ? [0, 1, 2].find(n => pages.x + Marks.sum(pages, "bare") + (n > 1 ? 0 : Marks.sum(pages, n ? "own" : "full")) + 320 + right.need(n) + flap.width <= width) ?? 3 : 0

    function enter(team) {
        if (team) Windows.enter(team);
    }

    // The window is as high as the tall band and what is under it. The mouse goes through where nothing is drawn.
    Region {
        id: paper
        readonly property real unit: root.bar?.unit ?? 1
        x: 0; y: Math.floor(band.y * unit)
        width: root.bar?.width ?? 0; height: Math.ceil(band.height * unit)
    }
    onVisibleChanged: if (visible && bar) bar.mask = paper
    Component.onCompleted: if (visible && bar) bar.mask = paper
    Component.onDestruction: if (bar?.mask === paper) bar.mask = null

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "custom") return;
            if (event.data === "aryshell open") held.restart();
            else if (["aryshell go", "aryshell leave"].includes(event.data)) { held.stop(); root.turning = false }
            else if (event.data === "aryshell notices" && !Busy.on && root.bar?.screen.name === Hyprland.focusedMonitor?.name) list.toggle(bell);
        }
    }
    Timer { id: held; interval: 100; onTriggered: root.turning = true }

    Rectangle {
        id: band
        width: root.width
        y: (root.height - 42) * (1 - root.open)
        height: 42 + 230 * root.open
        color: root.t.dark.obi
        clip: true

        Item {
            id: strip
            width: parent.width
            height: 42 + 22 * root.open

            Mono {
                id: brand
                t: root.t
                x: 22 + 98 * root.open
                anchors.verticalCenter: parent.verticalCenter
                text: Quickshell.env("USER") + "/index_"
                elide: Text.ElideNone
                color: root.ink
                font.bold: true
                MouseArea { anchors { fill: parent; margins: -14 } onClicked: Hyprland.dispatch('hl.dsp.event("aryshell command")') }
            }
            Row {
                id: pages
                x: brand.x + brand.width + 22
                height: parent.height
                Repeater {
                    model: Windows.teams
                    Rectangle {
                        id: page
                        required property var modelData
                        required property int index
                        readonly property bool on: index === Windows.currentOn(root.bar?.screen?.name)
                        readonly property bool lone: modelData.id < 0 && word.visible       // a named one needs no letter beside its name
                        readonly property real bare: number.implicitWidth + (on ? 36 : 24)
                        readonly property real full: word.text ? Math.min(word.implicitWidth, 160) + 7 : 0
                        readonly property real own: on ? full : 0
                        width: bare + (word.visible ? full - (lone ? number.implicitWidth + 7 : 0) : 0); height: parent.height
                        color: on ? root.ink : over.containsMouse ? Qt.alpha(root.ink, 0.12) : "transparent"
                        Serif {
                            id: number
                            t: root.t
                            visible: !page.lone
                            x: page.on ? 18 : 12
                            anchors.verticalCenter: parent.verticalCenter
                            text: page.modelData.mark
                            color: page.on ? root.acid : root.ink
                            opacity: page.on || page.modelData.windows.length ? 1 : 0.6
                            font.pixelSize: 23
                        }
                        Serif {
                            id: word
                            t: root.t
                            visible: text && (page.on ? root.level < 2 : root.level < 1)
                            x: page.lone ? number.x : number.x + number.width + 7
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth, 160)
                            text: Windows.called(page.modelData).replace(/^\d+ ?/, "")
                            color: number.color
                            opacity: number.opacity
                            font { pixelSize: 21; italic: true }
                        }
                        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.enter(page.modelData) }
                    }
                }
            }
            Row {
                id: heading
                readonly property real room: right.x - x - 26
                x: pages.x + pages.width + 26
                height: parent.height
                spacing: 12
                visible: room > 60
                Mono {
                    id: app
                    t: root.t
                    visible: text
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, heading.room)
                    text: root.turning ? "contents" : Command.open ? "index" : root.front ? Apps.of(root.front).name : ""
                    color: root.ink
                    font { pixelSize: 16; bold: true }
                }
                Serif {
                    t: root.t
                    anchors.verticalCenter: parent.verticalCenter
                    visible: width > 30
                    width: Math.min(implicitWidth, Math.max(0, heading.room - (app.visible ? app.width + 12 : 0)))
                    text: root.turning ? "choosing a chapter" : Command.open ? Command.query || "looking something up" : root.front ? Apps.title(root.front) : "nothing open on this page"
                    color: root.ink
                    font { pixelSize: 22; italic: true }
                }
            }
            // As in a table of contents: dots lead from the title to what stands at the end of the line.
            Shape {
                x: heading.x + heading.width + 14
                y: strip.height / 2 + 8
                width: right.x - 20 - x; height: 3
                visible: width > 30
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: root.ink; strokeWidth: 2.6; fillColor: "transparent"
                    strokeStyle: ShapePath.DashLine; capStyle: ShapePath.RoundCap; dashPattern: [0.01, 3.45]
                    startX: 2; startY: 1.5
                    PathLine { x: Math.max(2, right.x - 20 - heading.x - heading.width - 16); y: 1.5 }
                }
            }
            // The window in front, as its icon in a dock: a middle click closes it, a right click asks.
            MouseArea {
                enabled: !!root.front && !root.turning && !Command.open && heading.visible
                x: heading.x; width: heading.width; height: parent.height
                acceptedButtons: Qt.MiddleButton | Qt.RightButton
                onClicked: event => {
                    if (event.button === Qt.MiddleButton) return Windows.close(root.front);
                    offers.w = root.front;
                    offers.toggle(heading);
                }
            }

            // What is as usual stands in black on the band. What wants something is turned round, in a black capsule.
            component Cell: BarMark {
                id: cell
                readonly property bool turned_: what === "bell" ? mark.value !== "" : mark.hot && what !== "vpn"
                from: Qt.resolvedUrl("signs/")
                tip: word_
                gap: root.level ? 16 : 21
                pad: turned_ ? 14 : 0
                size: what === "vpn" && mark.hot ? 34 : 24
                pale: !turned_
                ink: turned_ ? root.acid : root.ink
                font { family: root.t.fonts.display; pixelSize: 20; bold: true }
                onOpens: list => root.unfold(list, cell)
                Rectangle {
                    z: -1
                    visible: cell.turned_ || cell.containsMouse
                    x: cell.turned_ ? cell.gap / 2 : 0; anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 2 * x; height: 36; radius: 18
                    color: cell.turned_ ? root.ink : Qt.alpha(root.ink, 0.12)
                }
            }
            BarWord {
                id: word_
                bar: root.bar; above: true; reach: strip.height + (root.open ? 312 : 0) + 8
                look: Rectangle {
                    property alias text: says.text
                    width: says.implicitWidth + 26; height: 34
                    color: root.ink
                    Serif { id: says; t: root.t; anchors.centerIn: parent; color: root.acid; font { pixelSize: 18; bold: true; italic: true } }
                }
            }
            Row {
                id: right
                function need(n) { return Marks.sum(right, "bare", song) + Marks.sum(right, "one", song) * (n ? 16 : 21) + (Marks.all.song.here && !song.told ? Math.min(song.full, n ? 160 : 300) + (n ? 48 : 53) : 0) }
                anchors { right: flap.left; rightMargin: 0 }
                height: parent.height
                Cell {
                    id: song
                    readonly property bool told: root.bare && Look.shows("music")     // the band tells it already
                    what: "song"
                    visible: mark.here && !told && root.level < 3
                    most: root.level ? 160 : 300
                    opacity: mark.off ? 0.6 : 1
                    font { bold: false; italic: true }
                }
                Repeater {
                    model: Marks.names.slice(1)
                    // The programs with a sound of their own are behind the right button of the volume.
                    Cell { id: one_; required property string modelData; what: modelData; act: modelData === "vol" ? event => { if (event.button === Qt.RightButton) outputs.toggle(one_); return event.button === Qt.RightButton } : null }
                }
                BarTray { side: 30; ink: root.ink; tip: word_; onAsks: (item, sign) => trayMenu.ask(item, sign) }
                Cell { id: bell; what: "bell" }
            }
            // The band is folded at its end, and its black back carries the time.
            Item {
                id: flap
                anchors.right: parent.right
                width: moment.width + 68 + 98 * root.open; height: parent.height
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: "transparent"; fillColor: root.ink
                        startX: 24; startY: 0
                        PathLine { x: flap.width; y: 0 }
                        PathLine { x: flap.width; y: flap.height }
                        PathLine { x: 0; y: flap.height }
                    }
                }
                Row {
                    id: moment
                    x: 44
                    height: parent.height
                    component Moment: Serif {
                        id: when
                        property real outer: 0
                        t: root.t
                        anchors.verticalCenter: parent.verticalCenter
                        elide: Text.ElideNone
                        color: root.acid
                        MouseArea { x: -8; y: (parent.height - height) / 2; width: parent.width + 8 + when.outer; height: strip.height; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => Busy.toggle(event.button === Qt.RightButton ? "config" : "dashboard") }
                    }
                    Moment { text: Settings.date(clock.date, "ddd d MMM").toLowerCase(); font { pixelSize: 20; italic: true } }
                    BarMark { what: "settings"; from: Qt.resolvedUrl("signs/"); pale: false; tip: word_; gap: 30 }
                    Moment { outer: 24 + 98 * root.open; text: Settings.time(clock.date); font { pixelSize: 36; bold: true } }
                }
            }
        }
        Dashes { visible: root.open > 0; y: 64; width: parent.width; color: root.ink }
        // The blurbs cost nothing while the band is a strip.
        Loader { active: root.bare; x: 120; y: 65; width: parent.width - 240; height: 207; sourceComponent: Blurbs { t: root.t } }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    Popout {
        id: trayMenu
        property var item: null
        t: root.t
        bar: root.bar
        lift: root.bare ? 364 : 42
        onVisibleChanged: if (!visible) item = null
        onItemChanged: if (!item) visible = false
        function ask(one, sign) { const same = item === one; visible = false; if (!same) { item = one; toggle(sign) } }
        Loader {
            width: parent.width
            active: !!trayMenu.item?.menu
            sourceComponent: TrayMenu { t: root.t; c: trayMenu.c; menu: trayMenu.item.menu; onDone: trayMenu.visible = false }
        }
    }

    // A leaf of the colophon by itself.
    component Leaf: Popout {
        id: leaf
        property string what
        t: root.t
        bar: root.bar
        wide: 496
        lift: root.bare ? 364 : 42
        onVisibleChanged: if (visible) inner.setSource(what + ".qml", { t: root.t, c: Qt.binding(() => leaf.c), width: 416 }); else inner.source = ""
        // The question comes on top: the leaf grows upward, and no line may move under the mouse.
        Item {
            readonly property real asks: ask.item?.visible ? ask.height + 16 : 0
            width: parent.width; height: inner.height + asks + 72
            Loader { id: ask; active: leaf.visible; x: 40; y: 36; sourceComponent: Ask { t: root.t; width: 416 } }
            Loader { id: inner; x: 40; y: 36 + parent.asks; width: 416 }
        }
    }
    // The power profiles have no leaf here: they stand in the colophon.
    function unfold(name, item) { const leaf = ({ networks, devices, notes: list })[name]; if (leaf) leaf.toggle(item); else if (name === "vpn") Hyprland.dispatch('hl.dsp.exec_cmd("mullvad-vpn")'); else Busy.toggle("config") }
    Leaf { id: networks; what: "Networks" }
    Leaf { id: devices; what: "Devices" }
    Leaf { id: outputs; what: "Outputs" }

    // What can be done with a window.
    Popout {
        id: offers
        property var w: null
        t: root.t
        bar: root.bar
        wide: 420
        lift: root.bare ? 364 : 42
        onVisibleChanged: if (!visible) w = null
        Item {
            width: parent.width; height: things.height + 56
            Column {
                id: things
                x: 40; y: 28
                width: 336
                Repeater {
                    model: Windows.choices(offers.w)
                    Entry { required property var modelData; t: root.t; c: offers.c; text: modelData.name; onClicked: { const run = modelData.run; offers.visible = false; run() } }
                }
            }
        }
    }

    Popout {
        id: list
        t: root.t
        bar: root.bar
        wide: 680
        lift: root.bare ? 364 : 42
        onVisibleChanged: { Notifs.shown = Notifs.shown.filter(note => note.critical); Notifs.readAll() }
        keys: event => Notifs.key(event)
        Column {
            width: parent.width
            Item {
                width: parent.width; height: 74
                Serif { t: root.t; x: 40; anchors.verticalCenter: parent.verticalCenter; text: "Slips"; color: list.c.fg; font.pixelSize: 40 }
                Mono { t: root.t; x: 146; y: 34; text: Notifs.all.length ? Notifs.all.length + " kept" : "none"; color: list.c.muted; font.pixelSize: 16 }
                Row {
                    anchors { right: parent.right; rightMargin: 40; verticalCenter: parent.verticalCenter }
                    spacing: 10
                    Key { t: root.t; ink: list.c.fg; faint: list.c.muted; back: list.c.bg; key: Notifs.quiet ? "quiet: on" : "quiet: off"; strong: Notifs.quiet; button: true; onClicked: Notifs.toggleQuiet() }
                    Key { t: root.t; ink: list.c.fg; faint: list.c.muted; back: list.c.bg; visible: Notifs.all.length > 0; key: "clear all"; button: true; onClicked: Notifs.clear() }
                }
            }
            Rectangle { x: 40; width: parent.width - 80; height: 2; color: list.c.rule }
            Item {
                visible: !Notifs.all.length
                width: parent.width; height: 96
                Serif { t: root.t; anchors.centerIn: parent; text: "No slips between these pages."; color: list.c.muted; font { pixelSize: 26; italic: true } }
            }
            Item {
                visible: Notifs.all.length > 0
                width: parent.width
                height: notes.height + 48
                ListView {
                    id: notes
                    y: 24
                    width: parent.width
                    height: Math.min(contentHeight, 900)
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    readonly property var all: list.visible ? [].concat(...Notifs.groups.map(group => group.notes)) : []
                    model: ScriptModel { values: notes.all }
                    Connections { target: Notifs; function onChosenChanged() { if (Notifs.chosen) notes.positionViewAtIndex(notes.all.indexOf(Notifs.chosen), ListView.Contain) } }
                    // The first of a program and a day has a heading, the others lie close under it.
                    delegate: Column {
                        id: kept
                        required property var modelData
                        required property int index
                        readonly property var group: Notifs.groups.find(group => group.notes[0] === modelData) ?? null
                        width: notes.width
                        topPadding: !index ? 0 : group ? 14 : 4
                        Serif { t: root.t; visible: kept.group?.first ?? false; x: 40; height: 40; text: Words.title(kept.group?.day ?? ""); color: list.c.fg; font { pixelSize: 26; italic: true } }
                        Mono { t: root.t; visible: (kept.group?.notes.length ?? 0) > 1; x: 40; height: 30; text: "// " + (kept.group?.app ?? "").toLowerCase() + " · " + (kept.group?.notes.length ?? 0) + " slips"; color: list.c.muted; font { pixelSize: 16; letterSpacing: 1.3 } }
                        Item {
                            width: 640; height: slip.height
                            Ribbon { visible: Notifs.chosen === kept.modelData; y: 24; width: 34; height: 28; color: list.c.obi }
                            Slip { id: slip; x: 40; t: root.t; note: kept.modelData }
                        }
                    }
                }
            }
        }
    }
}
