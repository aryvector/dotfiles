import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.core
import qs.services
import "wire.js" as Lay

// A power line. Every workspace is a pole and every window a node on the wire, in the order they stand on the screen; the
// frame holds what is on the screen now, and a floating window hangs lower. At its right end are the instruments.
Rectangle {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    property var bar: null                // its window, for what it opens; without one it is only a picture
    property int shown: Windows.currentOn(bar?.screen?.name)   // the pole that is lit
    property var chosen: null             // the window that is lit instead of the focused one
    property string travels: ""           // said instead of the title: the switcher is open
    readonly property var front: Windows.frontOn(bar?.screen?.name)
    readonly property var lit: chosen ?? front

    height: 64
    color: c.bg

    // Quickshell does not follow a window that moves or changes its size.
    Connections {
        target: root.bar ? Hyprland : null
        function onRawEvent(event) { if (/^(openwindow|closewindow|movewindowv2|activewindowv2|changefloatingmode|fullscreen|workspacev2|configreloaded)$/.test(event.name)) ask.restart() }
    }
    Timer { id: ask; interval: 60; onTriggered: Hyprland.refreshToplevels() }

    Wire { id: wire; at: root.shown; lit: root.lit }

    component Word: Mono { t: root.t; anchors.verticalCenter: parent?.verticalCenter; color: root.c.fg }

    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: root.c.line }

    Row {
        x: 24
        height: parent.height
        Word { text: Quickshell.env("USER").slice(0, 12); font { pixelSize: 20; bold: true } }
        Word { text: "/"; color: root.c.acc; font { pixelSize: 20; bold: true } }
        Word { text: "index"; font { pixelSize: 20; bold: true } }
        Word { text: "_"; color: root.c.acc; font { pixelSize: 20; bold: true } }
    }
    MouseArea { width: 160; height: parent.height; onClicked: Hyprland.dispatch('hl.dsp.event("aryshell command")') }
    Row {
        x: 172
        width: Film.on ? 210 : 300; height: parent.height
        readonly property var pole: wire.poles.find(pole => pole.here) ?? null
        Word { id: what; width: Math.min(implicitWidth, 160); text: root.travels ? root.chosen ? Apps.of(root.chosen).name.toLowerCase() : parent.pole?.name ?? "" : Command.open ? "launcher" : root.lit ? Apps.of(root.lit).name.toLowerCase() : parent.pole?.name ?? "" }
        Word { readonly property string says: root.travels || (Command.open ? "super + space" : root.lit ? Apps.title(root.lit) : "nothing open here"); visible: says; width: Math.min(implicitWidth, parent.width - what.width); text: " · " + says; color: root.c.muted; font.pixelSize: 14 }
    }

    Loader { id: choices; active: !!root.bar; sourceComponent: Choices { t: root.t; c: root.c; bar: root.bar } }

    Row {       // the screen is recorded
        visible: Film.on
        x: 396; height: parent.height
        spacing: 8
        Item {      // a round light in pixels of 2
            anchors.verticalCenter: parent.verticalCenter
            width: 14; height: 14
            Repeater { model: [0, 2, 4]; Rectangle { required property int modelData; x: 4 - modelData; y: modelData; width: 14 - 2 * x; height: 14 - 2 * y; color: root.c.rec } }
        }
        Word { text: Film.time }
        TapHandler { margin: 8; onTapped: Film.toggle() }
    }

    // ---- the wire
    Item {
        id: line
        x: 500
        width: right.x - 28 - x; height: parent.height
        clip: true
        readonly property real spare: song.visible ? 48 : 0                         // the sign of the song always has its place
        readonly property var laid: Lay.lay(wire.poles, width - spare)

        Rectangle { y: 31; width: parent.width; height: 2; color: root.c.dim }
        Rectangle { visible: !!line.laid.view; x: line.laid.view?.x ?? 0; y: 6; width: line.laid.view?.w ?? 0; height: 52; color: "transparent"; border { width: 1; color: root.c.acc } }
        Repeater {
            model: line.laid.items.length
            Item {
                id: thing
                required property int index
                readonly property var own: line.laid.items[index] ?? ({ kind: "", p: 0, n: -1, x: 0, w: 0, box: 40, named: false })
                readonly property var pole: wire.poles[own.p] ?? null
                readonly property var node: pole?.nodes[own.n] ?? null
                readonly property bool lit: node?.lit ?? false
                x: own.x
                width: own.w; height: 64

                Item {      // a pole
                    visible: thing.own.kind === "pole"
                    readonly property color ink: thing.pole?.here ? root.c.tone : root.c.muted
                    anchors.fill: parent
                    Rectangle { x: 13; y: 5; width: 2; height: 34; color: parent.ink }
                    Rectangle { x: 5; y: 11; width: 18; height: 2; color: parent.ink }
                    Rectangle { x: 8; y: 18; width: 12; height: 2; color: parent.ink }
                    Repeater { model: [5, 21]; Rectangle { required property int modelData; x: modelData; y: 7; width: 2; height: 4; color: parent.ink } }
                    Rectangle {     // its number stands on a plate at its foot
                        x: 2; y: 38
                        width: 24; height: 22
                        color: thing.pole?.here ? root.c.acc : over.containsMouse ? root.c.ghost : root.c.bg
                        border { width: 1; color: thing.pole?.here ? root.c.acc : thing.pole?.nodes.length ? root.c.muted : root.c.line }
                        Dot { t: root.t; anchors.centerIn: parent; text: thing.pole?.mark ?? ""; color: thing.pole?.here ? root.c.onAcc : thing.pole?.nodes.length || over.containsMouse ? root.c.fg : root.c.muted }
                    }
                }
                Rectangle {
                    visible: thing.own.kind === "empty"
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width; height: 24
                    color: root.c.bg
                    Mono { t: root.t; anchors.centerIn: parent; text: (thing.pole?.name ?? "") + " · empty"; color: root.c.muted; font.pixelSize: 14 }
                }
                Item {      // a window
                    visible: thing.own.kind === "node"
                    y: 32 - thing.own.box / 2 + (thing.node?.floating ? 8 : 0)
                    width: parent.width; height: thing.own.box
                    Rectangle { visible: thing.own.named; x: thing.own.box; width: parent.width - x; height: 24; anchors.verticalCenter: parent.verticalCenter; color: root.c.bg }
                    Rectangle {
                        width: thing.own.box; height: width
                        color: thing.lit ? root.c.ghost : root.c.bg
                        border { width: thing.node?.floating ? 0 : thing.lit ? 2 : 1; color: thing.lit ? root.c.tone : over.containsMouse ? root.c.muted : root.c.line }
                        Loader { active: thing.node?.floating ?? false; anchors.fill: parent; sourceComponent: Dashed { color: thing.lit ? root.c.tone : root.c.muted } }
                        Emblem { anchors.centerIn: parent; width: thing.own.box === 40 ? 32 : 20; height: width; t: root.t; c: root.c; w: thing.node?.w ?? null; opacity: thing.pole?.here ? 1 : 0.55 }
                    }
                    Mono { t: root.t; visible: thing.own.named; x: thing.own.box + 6; width: parent.width - x - 4; anchors.verticalCenter: parent.verticalCenter; text: thing.node?.name ?? ""; color: thing.lit ? root.c.fg : root.c.muted; font.pixelSize: 14 }
                }
                MouseArea {
                    id: over
                    anchors { fill: parent; leftMargin: -5; rightMargin: -5 }
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    onClicked: event => {
                        if (!thing.node) { if (thing.pole && event.button === Qt.LeftButton) wire.enter(thing.pole) }
                        else if (event.button === Qt.LeftButton) wire.travel(thing.node.w);
                        else if (event.button === Qt.MiddleButton) Windows.close(thing.node.w);
                        else choices.item?.ask(thing.node.w, thing);
                    }
                }
            }
        }

        // ---- the song, where the wire leaves the last pole: only as long as the rest of it, and at least its sign
        Item {
            id: song
            readonly property real most: Math.min(440, line.width - line.laid.wide - 24)
            readonly property bool said: most > 130
            visible: !!root.bar && Media.here
            x: line.width - width
            width: said ? Math.min(most, long.advanceWidth + 46) : 34; height: 64
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width; height: 34
                color: listen.containsMouse ? root.c.ghost : root.c.bg
                border { width: 1; color: Media.playing ? root.c.dim : root.c.line }
            }
            Item {
                anchors.fill: parent
                opacity: Media.playing ? 1 : 0.55
                Item {      // playing or paused, in pixels of 2
                    x: 11; anchors.verticalCenter: parent.verticalCenter
                    width: 12; height: 12
                    Repeater { model: Media.playing ? [12, 8, 4] : []; Rectangle { required property int modelData; required property int index; x: 4 * index; y: 2 * index; width: 4; height: modelData; color: root.c.tone } }
                    Repeater { model: Media.playing ? [] : [0, 8]; Rectangle { required property int modelData; x: modelData; width: 4; height: 12; color: root.c.tone } }
                }
                TextMetrics { id: long; font: words.font; text: words.text }
                Mono { id: words; visible: song.said; t: root.t; x: 32; width: parent.width - x - 10; anchors.verticalCenter: parent.verticalCenter; text: [Media.title, Media.artist].filter(part => part).join(" · ").toLowerCase(); color: root.c.fg; font.pixelSize: 14 }
            }
            MouseArea { id: listen; anchors.fill: parent; hoverEnabled: true; onClicked: Media.toggle() }
        }
    }

    Row {
        id: right
        anchors { right: parent.right; rightMargin: 24 }
        height: parent.height
        spacing: 20
        onWidthChanged: if (root.bar) Lay.reach.right = width + 24
        Loader {
            height: parent.height
            active: root.bar
            visible: active
            sourceComponent: Meters { t: root.t; c: root.c; bar: root.bar; height: 64 }
        }
        Word {
            height: parent.height; verticalAlignment: Text.AlignVCenter
            text: Settings.date(clock.date, "ddd d MMM").toLowerCase()
            color: root.c.muted; font.pixelSize: 14
            TapHandler { enabled: !!root.bar; margin: 10; onTapped: Busy.toggle("dashboard") }
        }
        // Next to the time at the outer end, so nothing that comes or goes in the bar moves it.
        Emblem {
            visible: !!root.bar
            anchors.verticalCenter: parent.verticalCenter
            t: root.t; c: root.c
            width: 24; height: 24
            app: ({ emblem: "settings", name: "config" })
            on: Busy.sheet === "config"
            Rectangle { z: -1; visible: parent.on; anchors { fill: parent; margins: -4 } color: root.c.acc }
            MouseArea { anchors { fill: parent; margins: -10 } onClicked: Busy.toggle("config") }
        }
        Dot {
            height: parent.height; verticalAlignment: Text.AlignVCenter
            t: root.t
            text: Settings.time(clock.date)
            color: root.c.fg; font.pixelSize: 32
            TapHandler { enabled: !!root.bar; margin: 10; onTapped: Busy.toggle("dashboard") }
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
