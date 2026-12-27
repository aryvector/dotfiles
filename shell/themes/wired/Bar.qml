import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import qs.core
import qs.services
import "wire.js" as Lay

// A power line. Every workspace is a pole; the windows of the one you are in hang from the wire, in the order they stand on the
// screen, and a floating one hangs lower. For the windows of the others there is a mark each. At the right hang the instruments.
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

    // What gives way when all of it does not fit: 1, fewer signs of windows, and the song and the instruments get narrower; 2, no
    // marks for the windows elsewhere; 3, the song is not there. The title takes what is left. Only widths that the answer does
    // not change.
    readonly property int level: bar ? [0, 1, 2].find(n => line.x + wire.poles.reduce((sum, pole) => sum + (pole.here ? 56 + hang(pole, n) : 42 + (n > 1 ? 0 : marks(pole))), 0) + 320 + (meters.item?.need(n) ?? 0) + end.width <= width) ?? 3 : 0
    function marks(pole) { return pole.nodes.length ? 10 * Math.min(4, pole.nodes.length) + 4 : 0 }
    function most(n) { return n > 1 ? 2 : n ? 4 : 8 }
    function hang(pole, n) { return 36 * Math.min(pole.nodes.length, most(n)) + (pole.nodes.length > most(n) ? 34 : 0) }

    // The wire, and the ground far below it.
    Rectangle { y: 18; width: parent.width; height: 2; color: root.c.acc; opacity: 0.75 }
    Image { y: 58; width: parent.width; height: 1; fillMode: Image.Tile; horizontalAlignment: Image.AlignLeft; opacity: Look.light ? 0.4 : 1; source: `data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' width='8' height='1'><rect width='2' height='1' fill='%23${String(root.c.line).slice(-6)}'/></svg>` }

    Mono {
        id: name
        t: root.t
        x: 24; y: 20; height: 42
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideNone
        textFormat: Text.StyledText
        text: `${Quickshell.env("USER").slice(0, 12)}<font color="${root.c.acc}">/</font>index<font color="${root.c.acc}">_</font>`
        color: root.c.fg; font.pixelSize: 21
    }
    MouseArea { width: line.x; height: parent.height; onClicked: Hyprland.dispatch('hl.dsp.event("aryshell command")') }
    Loader { id: choices; active: !!root.bar; sourceComponent: Choices { t: root.t; c: root.c; bar: root.bar } }

    Row {
        id: line
        x: Math.ceil(name.width) + 44
        height: parent.height
        Repeater {
            model: wire.poles
            Row {
                id: pole
                required property var modelData
                readonly property bool here: modelData.here
                readonly property var nodes: modelData.nodes
                // The lit one is always among them.
                readonly property var hung: { const some = nodes.slice(0, root.most(root.level)), at = nodes.findIndex(node => node.lit); if (at >= some.length) some[some.length - 1] = nodes[at]; return here ? some : [] }
                height: line.height; rightPadding: hung.length ? 8 : 0
                MouseArea {
                    id: over
                    readonly property color ink: pole.here ? root.c.acc : containsMouse ? root.c.fg : root.c.muted
                    width: pole.here ? 48 : 42 + (root.level > 1 ? 0 : root.marks(pole.modelData)); height: parent.height
                    hoverEnabled: true
                    onClicked: wire.enter(pole.modelData)
                    // The pole: a post, two cross-arms and their insulators.
                    Repeater { model: [[13, 5, 2, 34], [3, 10, 22, 2], [6, 18, 16, 2], [3, 6, 2, 4], [23, 6, 2, 4], [6, 14, 2, 4], [20, 14, 2, 4]]; Rectangle { required property var modelData; x: modelData[0]; y: modelData[1]; width: modelData[2]; height: modelData[3]; color: over.ink } }
                    Rectangle {     // its number stands on a plate at its foot
                        x: 1; y: 35
                        width: 26; height: 25
                        color: pole.here ? root.c.acc : root.c.bg
                        border { width: pole.nodes.length || pole.here ? 2 : 0; color: over.ink }
                        Loader { active: !pole.nodes.length && !pole.here; anchors.fill: parent; sourceComponent: Dashed { color: over.ink } }
                        Dot { t: root.t; anchors.centerIn: parent; renderType: Text.QtRendering; text: pole.modelData.mark; color: pole.here ? root.c.onAcc : pole.nodes.length ? root.c.fg : root.c.muted; font.pixelSize: 20 }
                    }
                    Repeater { model: pole.here || root.level > 1 ? 0 : Math.min(4, pole.nodes.length); Rectangle { required property int index; x: 34 + 10 * index; y: 20; width: 4; height: 12; color: root.c.muted } }
                }
                Repeater {
                    model: ScriptModel { values: pole.hung; objectProp: "w" }
                    MouseArea {
                        id: node
                        required property var modelData
                        readonly property string word: modelData.name
                        readonly property real low: modelData.floating ? 4 : 0
                        width: 36; height: line.height
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                        onContainsMouseChanged: meters.item?.tip.over(node, containsMouse)
                        onClicked: event => {
                            if (event.button === Qt.LeftButton) wire.travel(node.modelData.w);
                            else if (event.button === Qt.MiddleButton) Windows.close(node.modelData.w);
                            else choices.item?.ask(node.modelData.w, node);
                        }
                        Rectangle { x: 17; y: 20; width: 2; height: 9 + node.low; color: node.modelData.lit ? root.c.acc : root.c.muted }
                        TraySign {
                            id: face
                            x: 4; y: 27 + node.low
                            app: Apps.of(node.modelData.w); ink: root.c.fg
                            opacity: node.modelData.lit || node.containsMouse ? 1 : 0.55
                            layer { enabled: node.modelData.lit; effect: MultiEffect { brightness: Look.light ? 0.9 : 0.1; colorization: 1; colorizationColor: root.c.acc } }
                        }
                    }
                }
                Mono { t: root.t; visible: pole.here && pole.nodes.length > pole.hung.length; width: 34; y: 20; height: 42; verticalAlignment: Text.AlignVCenter; text: "+" + (pole.nodes.length - pole.hung.length); color: root.c.muted; font { pixelSize: 15; bold: true } }
            }
        }
    }
    Row {
        id: titled
        readonly property var pole: wire.poles.find(pole => pole.here) ?? null
        readonly property real room: root.width - end.width - meters.width - x - 26
        x: line.x + line.width + 12
        y: 20; height: 42
        visible: room > 60
        spacing: 12
        Dot { id: what; t: root.t; height: parent.height; verticalAlignment: Text.AlignVCenter; renderType: Text.QtRendering; width: Math.ceil(Math.min(implicitWidth, 200, titled.room)); text: root.travels ? root.chosen ? Apps.of(root.chosen).name.toLowerCase() : titled.pole?.name ?? "" : Command.open ? "launcher" : root.lit ? Apps.of(root.lit).name.toLowerCase() : titled.pole?.name ?? ""; color: root.c.fg; font.pixelSize: 21 }
        Mono { t: root.t; height: parent.height; verticalAlignment: Text.AlignVCenter; visible: text && width > 40; width: Math.min(implicitWidth, titled.room - what.width - 12); text: root.travels || (Command.open ? "super + space" : root.lit ? Apps.title(root.lit) : "nothing open here"); color: root.c.muted; font.pixelSize: 15 }
    }

    Loader {
        id: meters
        anchors.right: end.left
        height: parent.height
        active: !!root.bar
        sourceComponent: Meters { t: root.t; c: root.c; bar: root.bar; level: root.level; height: 64; onAfterChanged: Lay.reach.right = after + end.width; Component.onCompleted: Lay.reach.right = after + end.width }
    }
    Row {
        id: end
        anchors.right: parent.right
        height: parent.height
        Dot {
            t: root.t
            y: 20; height: 42; verticalAlignment: Text.AlignVCenter
            renderType: Text.QtRendering
            leftPadding: 10; width: Math.ceil(implicitWidth)
            text: Settings.date(clock.date, "ddd d MMM").toLowerCase()
            color: root.c.muted; font.pixelSize: 18
            MouseArea { y: -20; width: parent.width; height: 64; enabled: !!root.bar; onClicked: Busy.toggle("dashboard") }
        }
        // Next to the time at the outer end, so nothing that comes or goes in the bar moves it.
        BarMark {
            id: gear
            what: "settings"; visible: !!root.bar
            from: Qt.resolvedUrl("signs/"); tip: meters.item?.tip ?? null
            down: 9; gap: 24
            Rectangle { z: -1; x: 23; y: 18; width: 2; height: 8; color: root.c.acc }
        }
        Dot {
            t: root.t
            y: 18; height: 42; verticalAlignment: Text.AlignVCenter
            renderType: Text.CurveRendering
            leftPadding: 8; rightPadding: 24; width: Math.ceil(implicitWidth)
            text: Settings.time(clock.date)
            color: root.c.fg; font.pixelSize: 40
            MouseArea { y: -20; width: parent.width; height: 64; enabled: !!root.bar; onClicked: Busy.toggle("dashboard") }
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
