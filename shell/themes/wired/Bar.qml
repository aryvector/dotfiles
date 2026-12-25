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
    property int shown: Windows.current   // the pole that is lit
    property var chosen: null             // the window that is lit instead of the focused one
    property string travels: ""           // said instead of the title: the switcher is open
    readonly property var front: Windows.front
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
        readonly property var laid: Lay.lay(wire.poles, width)

        Rectangle { y: 31; width: parent.width; height: 2; color: root.c.dim }
        MouseArea { anchors.fill: parent; onWheel: event => wire.slide(event.angleDelta.y < 0 ? 1 : -1) }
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
                    Rectangle { x: 13; y: 22; width: 2; height: 42; color: parent.ink }
                    Rectangle { x: 6; y: 27; width: 16; height: 2; color: parent.ink }
                    Rectangle { x: 6; y: 33; width: 16; height: 2; color: parent.ink }
                    Dot { t: root.t; y: 3; width: 28; horizontalAlignment: Text.AlignHCenter; text: thing.pole?.mark ?? ""; color: thing.pole?.here ? root.c.acc : over.containsMouse ? root.c.fg : root.c.muted }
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
                    onClicked: if (thing.node) wire.travel(thing.node.w); else if (thing.pole) wire.enter(thing.pole)
                    onWheel: event => wire.slide(event.angleDelta.y < 0 ? 1 : -1)
                }
            }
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
        Dot { t: root.t; anchors.verticalCenter: parent.verticalCenter; text: Qt.formatTime(clock.date, "hh:mm"); color: root.c.fg; font.pixelSize: 32; MouseArea { anchors { fill: parent; margins: -12 } enabled: root.bar; onClicked: Busy.toggle("dashboard") } }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
