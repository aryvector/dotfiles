import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import qs.core
import qs.services

// One line of ink over the windows. On the empty desktop it keeps its room and steps back until the pointer is there:
// everything in it stands on the paper too. It stays while the screen is recorded: the way to stop that is in it.
Rectangle {
    id: root
    required property var t
    property var bar: null                // its window; without one it is only a picture
    readonly property var k: Object.assign({}, t, { c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark })
    readonly property var c: k.c
    // Hyprland still names the last window after a switch to an empty workspace.
    readonly property var front: Windows.frontOn(bar?.screen?.name)
    readonly property var team: Windows.teams[Windows.currentOn(bar?.screen?.name)] ?? null
    readonly property bool away: !!bar && Windows.bare.includes(bar.screen.name) && !Film.on && !hover.hovered && Busy.sheet !== "dashboard" && !trayMenu.visible && !list.visible && !offer.visible

    height: 40
    color: away ? "transparent" : c.bg
    HoverHandler { id: hover }

    // For a window: what a right click on its name offers.
    function ask(item, w) {
        const same = offer.w === w && offer.visible;
        offer.visible = false;
        if (same || !w) return;
        offer.w = w;
        offer.toggle(item);
    }

    // What gives way when all of it does not fit: 1, the song, the gaps and the name of the workspace get shorter; 2, the name is
    // not there; 3, the song is not there. The title takes what is left. Only widths that the answer does not change.
    readonly property int level: bar ? [0, 1, 2].find(n => 16 + brand.implicitWidth + 18 + Marks.sum(eyes, "bare") + (n < 2 ? Math.min(Marks.sum(eyes, "full"), n ? 140 : 190) + 6 : 0) + 14
        + Math.min(app.implicitWidth + words.implicitWidth, n ? 150 : 460) + 30 + Marks.sum(right, "bare", song) + Marks.sum(right, "one", song) * (n ? 16 : 19)
        + (Marks.all.song.here ? Math.min(song.full, n ? 160 : 300) + (n ? 47 : 50) : 0) + end.width <= width) ?? 3 : 0

    // Quickshell does not follow where a window stands: ask after everything that moves one.
    Connections {
        target: Hyprland
        enabled: !!root.bar
        function onRawEvent(event) {
            if (/^(openwindow|closewindow|movewindow|changefloatingmode|fullscreen|activewindow|workspace|configreloaded|togglegroup)$/.test(event.name)) ask.restart();
            else if (event.name === "custom" && event.data === "aryshell notices" && !Busy.on && root.bar.screen.name === Hyprland.focusedMonitor?.name) list.toggle(bell);
        }
    }
    Timer { id: ask; interval: 120; running: !!root.bar; onTriggered: { Hyprland.refreshMonitors(); Hyprland.refreshToplevels() } }
    // The desktop asks for the numbers while it shows. Beside windows this line does, half as often.
    Timer { interval: 4000; repeat: true; triggeredOnStart: true; running: !!root.bar && root.visible && !Windows.bare.length && !Busy.on; onTriggered: Stats.read() }

    // A sign with its number. Something urgent stands on a stroke of red, new notes on one of chartreuse.
    component Cell: BarMark {
        id: cell
        property color stroke: mark.hot ? root.c.deep : "transparent"
        from: Qt.resolvedUrl("signs/")
        tip: tip_
        gap: stroke.a ? 10 : root.level ? 16 : 19
        pad: stroke.a ? 18 : 0
        pale: stroke.a ? !mark.hot : Look.light
        ink: mark.hot ? "#ffffff" : stroke.a ? root.c.onAcc : root.c.fg
        spacing: 6
        drop: -1
        font { family: root.k.fonts.display; pixelSize: 20 }
        act: event => {
            if (what === "awake") Idle.setAwake(false);
            else if (what === "timer" && event.button === Qt.RightButton) Pomodoro.reset();
            else return false;
            return true;
        }
        onOpens: name => { if (name === "notes") list.toggle(cell); else Busy.toggle("config") }
        // Both ends of the stroke stay as they are drawn, only its middle gets longer.
        Shape {
            z: -1
            visible: cell.stroke.a > 0
            x: cell.gap / 2; width: cell.bare; height: 40
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: -1; fillColor: cell.stroke
                PathSvg {
                    path: {
                        const x = at => (at < 50 ? at : cell.bare - 100 + at).toFixed(1);
                        return `M${x(2)} 9Q${x(16)} 2 ${x(35)} 4Q${x(80)} 1 ${x(96)} 5L${x(99)} 8L${x(94)} 10L${x(100)} 14L${x(95)} 18L${x(99)} 24L${x(93)} 27L${x(98)} 32Q${x(80)} 38 ${x(56)} 36Q${x(22)} 40 ${x(5)} 35L${x(1)} 30L${x(4)} 24L${x(0)} 19L${x(3)} 14Z`;
                    }
                }
            }
        }
    }
    BarWord {
        id: tip_
        bar: root.bar; reach: 46
        look: Rectangle {
            property alias text: word.text
            width: word.implicitWidth + 28; height: 34
            color: root.c.fg
            Brush { id: word; k: root.k; anchors { centerIn: parent; verticalCenterOffset: -1 } color: root.c.bg; font.pixelSize: 18 }
        }
    }

    Item {
        anchors.fill: parent
        visible: !root.away

        Row {
            id: left
            x: 16
            height: 40
            Mono {
                id: brand
                k: root.k
                height: 40; verticalAlignment: Text.AlignVCenter
                rightPadding: 11
                text: Quickshell.env("USER") + `<font color="${root.c.accText}">/</font>index<font color="${root.c.accText}">_</font>`; textFormat: Text.StyledText
                MouseArea { anchors { fill: parent; leftMargin: -16 } onClicked: Hyprland.dispatch(`hl.dsp.event("aryshell command")`) }
            }
            Row {
                id: eyes
                Repeater {
                    model: Windows.teams
                    MouseArea {
                        id: eye
                        required property var modelData
                        readonly property bool here: modelData.id === root.team?.id
                        readonly property bool open: modelData.windows.length > 0
                        readonly property bool lone: modelData.id < 0 && name.visible       // a named one needs no letter beside its name
                        readonly property color ink: here || open || containsMouse ? root.c.fg : root.c.muted
                        readonly property real bare: (here ? 40 : 33) + 6 + number.implicitWidth + 15
                        readonly property real full: here ? name.implicitWidth : 0
                        width: bare + (name.visible ? name.width + (lone ? -number.implicitWidth : 6) : 0); height: 40
                        hoverEnabled: true
                        onClicked: Windows.enter(modelData)
                        Image {
                            id: lid
                            x: 7
                            anchors.verticalCenter: parent.verticalCenter
                            width: eye.here ? 40 : 33; height: eye.here ? 24 : 20
                            sourceSize: Qt.size(width, height)
                            source: root.k.dir + `art/bar-${eye.here ? "here" : eye.open || eye.containsMouse ? "open" : "shut"}${Look.light ? "-light" : ""}.svg`
                        }
                        Brush { id: number; k: root.k; visible: !eye.lone; x: lid.x + lid.width + 6; anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: -1 } text: eye.modelData.mark; color: eye.ink; font.pixelSize: 19 }
                        Brush {
                            id: name
                            k: root.k
                            visible: eye.here && root.level < 2 && text !== ""
                            x: eye.lone ? number.x : number.x + number.width + 6
                            anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: -1 }
                            width: Math.min(implicitWidth, root.level ? 140 : 190)
                            elide: Text.ElideRight
                            text: Windows.called(eye.modelData).replace(/^\d+ ?/, "")
                            font.pixelSize: 19
                        }
                    }
                }
            }
        }

        // What you are in. It gives way first.
        Row {
            id: title
            readonly property real room: right.x - 24 - x
            readonly property string how: {
                const o = root.front?.lastIpcObject;
                return !o ? "" : o.fullscreen ? "fullscreen" : o.floating ? "floats" : "";
            }
            x: left.x + left.width + 14
            height: 40
            spacing: 10
            visible: room > 60
            Brush { id: app; k: root.k; anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: -1 } width: Math.min(implicitWidth, Math.max(1, title.room)); elide: Text.ElideRight; text: root.front ? Apps.of(root.front).name.toLowerCase() : "nothing is open here"; color: root.front ? root.c.fg : root.c.muted }
            Mono { id: words; k: root.k; height: 40; verticalAlignment: Text.AlignVCenter; visible: title.room - app.width > 60; width: Math.max(1, Math.min(implicitWidth, title.room - app.width - 10)); text: [Apps.title(root.front), title.how].filter(part => part).join(" · "); color: root.c.muted }
        }
        MouseArea {
            x: title.x; width: Math.min(title.implicitWidth, title.room); height: 40
            enabled: title.visible && !!root.front
            acceptedButtons: Qt.MiddleButton | Qt.RightButton
            onClicked: event => event.button === Qt.MiddleButton ? Windows.close(root.front) : root.ask(title, root.front)
        }

        Row {
            id: right
            anchors { right: end.left; rightMargin: 4 }
            height: 40
            visible: !!root.bar
            Cell { id: song; what: "song"; visible: mark.here && root.level < 3; most: root.level ? 160 : 300; opacity: mark.off ? 0.5 : 1; spacing: 7; drop: 0; ink: root.c.muted; font { family: root.k.fonts.mono; pixelSize: 15 } }
            Repeater { model: Marks.names.slice(1, 7); Cell { required property string modelData; what: modelData } }
            // The load of the machine: a bar each for the processor, the graphics card and the memory, red when it gets too much.
            MouseArea {
                id: load
                readonly property var parts: [["cpu", Stats.cpu, Stats.cpuHeat], ["gpu", Stats.gpu, Stats.gpuHeat], ["memory", Stats.memoryAll ? 100 * Stats.memory / Stats.memoryAll : NaN, NaN]].filter(part => !isNaN(part[1]))
                readonly property string word: parts.map(part => `${part[0]} ${Math.round(part[1])}%` + (isNaN(part[2]) ? "" : `, ${Math.round(part[2])}°`)).join("  ·  ")
                readonly property real bare: 12 * parts.length - 2
                readonly property int one: 1
                visible: parts.length > 0
                width: bare + (root.level ? 16 : 19); height: 40
                acceptedButtons: Qt.NoButton
                hoverEnabled: true
                onContainsMouseChanged: tip_.over(load, containsMouse)
                Row {
                    anchors.centerIn: parent
                    spacing: 2
                    Repeater {
                        model: load.parts.length
                        Shape {
                            id: one
                            required property int index
                            readonly property real part: load.parts[index]?.[1] ?? 0
                            readonly property bool much: part > 85 || (load.parts[index]?.[2] ?? 0) >= 90
                            readonly property real edge: 22 - part / 5
                            width: 10; height: 24
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath { strokeWidth: -1; fillColor: Qt.alpha(root.c.fg, 0.28); PathSvg { path: "M1.500 2.500Q5 1.300 8.500 2.500Q9.200 12 8.300 21.500Q5 22.700 1.700 21.500Q.800 12 1.500 2.500Z" } }
                            ShapePath { strokeWidth: -1; fillColor: one.much ? root.c.deep : root.c.fg; PathSvg { path: `M1.300 ${one.edge}Q5 ${one.edge - 1.5} 8.700 ${one.edge + 0.5}Q9 ${Math.max(one.edge, 18)} 8.300 21.500Q5 22.700 1.700 21.500Q1 ${Math.max(one.edge, 18)} 1.300 ${one.edge}Z` } }
                        }
                    }
                }
            }
            Repeater { model: Marks.names.slice(7); Cell { required property string modelData; what: modelData } }
            BarTray { side: 30; ink: root.c.fg; lit: root.c.acc; tip: tip_; onAsks: (item, sign) => trayMenu.ask(item, sign) }
            Cell { id: bell; what: "bell"; stroke: mark.value ? root.c.acc : "transparent" }
        }
        Row {
            id: end
            anchors { right: parent.right; rightMargin: 16 }
            height: 40
            Mono { k: root.k; height: 40; verticalAlignment: Text.AlignVCenter; leftPadding: 6; rightPadding: 9; text: Settings.date(clock.date, "ddd d MMM").toLowerCase(); color: root.c.muted
                MouseArea { anchors.fill: parent; onClicked: Busy.toggle("dashboard") }
            }
            // The way to config stands right before the time, whatever comes and goes on the left.
            Cell { what: "settings"; gap: 18 }
            Brush { k: root.k; height: 40; verticalAlignment: Text.AlignVCenter; bottomPadding: 2; leftPadding: 5; text: Settings.time(clock.date); font.pixelSize: 30
                MouseArea { anchors { fill: parent; rightMargin: -16 } onClicked: Busy.toggle("dashboard") }
            }
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    Popout {
        id: trayMenu
        property var item: null
        k: root.k
        bar: root.bar
        title: "// " + (item ? Apps.ofTray(item).name.toLowerCase() : "")
        onVisibleChanged: if (!visible) item = null
        onItemChanged: if (!item) visible = false
        function ask(one, sign) { const same = item === one; visible = false; if (!same) { item = one; toggle(sign) } }
        Loader {
            width: parent.width
            active: !!trayMenu.item?.menu
            sourceComponent: TrayMenu { k: trayMenu.day; menu: trayMenu.item.menu; onDone: trayMenu.visible = false }
        }
    }
    Popout {
        id: offer
        property var w: null
        k: root.k
        bar: root.bar
        wide: 280
        title: "// " + (w ? Apps.of(w).name.toLowerCase() : "")
        onVisibleChanged: if (!visible) w = null
        Column {
            width: parent.width
            Repeater {
                model: Windows.choices(offer.w)
                Rectangle {
                    id: choice
                    required property var modelData
                    width: parent.width; height: 32
                    color: point.containsMouse ? offer.day.c.fg : "transparent"
                    Mono { k: offer.day; x: 10; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 20; text: choice.modelData.name; color: point.containsMouse ? offer.day.c.bg : offer.day.c.fg }
                    MouseArea { id: point; anchors.fill: parent; hoverEnabled: true; onClicked: { const run = choice.modelData.run; offer.visible = false; run() } }
                }
            }
        }
    }
    Popout {
        id: list
        k: root.k
        bar: root.bar
        wide: 476
        title: "// waiting"
        side: Notifs.all.length ? Notifs.all.length + " kept" : ""
        onPressed: event => Notifs.key(event)
        onVisibleChanged: { Notifs.shown = Notifs.shown.filter(note => note.critical); Notifs.readAll() }
        Column {
            width: parent.width
            spacing: 14
            Row {
                spacing: 8
                Btn { k: list.day; text: "quiet: " + (Notifs.quiet ? "on" : "off"); on: Notifs.quiet; onClicked: Notifs.toggleQuiet() }
                Btn { k: list.day; visible: Notifs.all.length > 0; text: "clear all"; onClicked: Notifs.clear() }
            }
            Column {
                visible: !Notifs.all.length
                spacing: 8
                bottomPadding: 6
                Brush { k: list.day; text: "Nothing waits for you."; font.pixelSize: 26 }
                Mono { k: list.day; text: "a click opens one, it stays here until you clear it"; color: list.day.c.muted; font.pixelSize: 14 }
            }
            ListView {
                id: notes
                width: parent.width
                height: Math.min(contentHeight, 1080)
                visible: count
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                // The notes themselves, group after group, so that one stays the same thing when another comes.
                model: ScriptModel { values: list.visible ? [].concat(...Notifs.groups.map(group => group.notes)) : [] }
                delegate: Column {
                    id: entry
                    required property var modelData
                    readonly property var group: Notifs.groups.find(group => group.notes[0] === modelData) ?? null      // it begins one
                    Mono { visible: !!entry.group?.first; k: list.day; height: 34; verticalAlignment: Text.AlignVCenter; text: entry.group ? "// " + entry.group.day.toLowerCase() : ""; color: list.day.c.muted; font.pixelSize: 14 }
                    Notice { k: list.day; note: entry.modelData; dated: true; leads: !!entry.group; many: entry.group?.notes.length ?? 0 }
                }
                Connections { target: Notifs; function onChosenChanged() { const at = notes.model.values.indexOf(Notifs.chosen); if (at >= 0) notes.positionViewAtIndex(at, ListView.Contain) } }
            }
            Mono { visible: notes.count > 0; k: list.day; text: "↑ ↓ choose · enter opens · delete takes it out"; color: list.day.c.muted; font.pixelSize: 14 }
        }
    }
}
