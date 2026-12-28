import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import qs.core
import qs.services
import "beasts.js" as Beasts

// The ground the town stands on: the workspaces as creatures on coloured cards, and at the other end the song, what is worth a
// look, the date and the hour. The card of the workspace in use stands higher than the bar: into the gap below the windows.
Item {
    id: root
    required property var t
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    property var bar: null                // its window, for what it opens
    readonly property string name: bar?.screen?.name ?? ""
    readonly property var team: Windows.teams[Windows.currentOn(name)] ?? null
    // What does not fit gives way: first the words of the weather and the vpn. The song takes what is left.
    readonly property real over: left.width + meters.width + end.width + 60 - width
    readonly property real room: width - left.width - meters.width - end.width - 60
    property bool tight: false
    onOverChanged: if (over > 0) tight = true; else if (over < -420) tight = false

    // Beside the high card the windows behind it get the clicks.
    Region {
        id: slab
        item: ground
        Region { item: spaces.high }
    }
    onVisibleChanged: if (visible && bar) bar.mask = slab
    Component.onCompleted: if (visible && bar) bar.mask = slab
    Component.onDestruction: if (bar?.mask === slab) bar.mask = null

    Item {
        id: ground
        anchors.bottom: parent.bottom
        width: parent.width; height: 64
        Face { c: root.c; ink: true; anchors { fill: parent; leftMargin: -6; rightMargin: -6; bottomMargin: -6 } }

        Row {
            id: left
            height: 64
            leftPadding: 24
            Row {
                id: spaces
                property Item high: null
                anchors { bottom: parent.bottom; bottomMargin: 7 }
                spacing: 8
                Repeater {
                    model: [...Array.from({ length: 6 }, (_, i) => i + 1), ...Windows.teams.map(team => team.id).filter(id => id < 1 || id > 6)]
                    MouseArea {
                        id: space
                        required property int modelData
                        required property int index
                        readonly property var team: Windows.teams.find(team => team.id === modelData) ?? null
                        readonly property bool here: !!team && team === root.team
                        readonly property bool full: here || (team?.windows.length ?? 0) > 0
                        readonly property bool known: modelData >= 1 && modelData <= 6
                        readonly property string word: Windows.called(modelData)
                        readonly property color tint: root.t.tints[index % 6]
                        onHereChanged: if (here) spaces.high = space
                        Component.onCompleted: if (here) spaces.high = space
                        anchors.bottom: parent.bottom
                        width: here ? 98 : 60; height: here ? 96 : 50
                        Behavior on width { enabled: Look.motion === "full" && !Busy.on; NumberAnimation { duration: 140; easing.type: Easing.OutQuad } }
                        Behavior on height { enabled: Look.motion === "full" && !Busy.on; NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        hoverEnabled: true
                        onContainsMouseChanged: meters.item?.tip.over(space, containsMouse)
                        onClicked: Windows.enter(team ?? { to: String(modelData) })
                        Item {
                            anchors.fill: parent
                            rotation: [-1.5, 1, -1, 1.5, -1, 1][space.index % 6]
                            Sheet { anchors.fill: parent; seed: space.index + 3; off: 1.2; fill: space.full ? space.tint : root.c.groundCard; ink: space.full ? root.c.onGround : root.c.groundMuted; thick: space.containsMouse ? 4 : 0 }
                            Shape {       // the light behind the creature
                                visible: space.full
                                anchors.fill: parent
                                ShapePath {
                                    strokeWidth: -1
                                    fillGradient: RadialGradient { centerX: space.width / 2; centerY: space.height * 0.4; focalX: centerX; focalY: centerY; centerRadius: space.height * 0.62; GradientStop { position: 0; color: "#70ffffff" } GradientStop { position: 1; color: "#00ffffff" } }
                                    PathRectangle { width: space.width; height: space.height }
                                }
                            }
                            Item {
                                visible: space.known
                                anchors.fill: parent
                                clip: true
                                Beast { anchors.horizontalCenter: parent.horizontalCenter; y: space.here ? 9 : 6; name: Beasts.order[space.modelData - 1] ?? "cat"; high: (space.here ? 142 : 88) * (["cat", "flat"].includes(name) ? 0.58 : 1); ink: space.full ? "#0d0304" : root.c.groundMuted; opacity: space.full ? 1 : 0.5 }
                            }
                            Big { visible: !space.known; t: root.t; anchors.centerIn: parent; width: Math.min(implicitWidth, parent.width - 8); size: space.modelData > 0 ? 32 : 24; text: Windows.called(space.modelData, true); color: "#0d0304" }
                        }
                    }
                }
            }
            Item { width: 22; height: 1 }
            // Whatever has no key in the hand: search, the folders, the settings.
            Repeater {
                model: [["find", "find"], ["folder", "places"], ["gear", "settings"]]
                MouseArea {
                    id: way
                    required property var modelData
                    readonly property string word: modelData[1]
                    readonly property bool on: word === "find" ? Command.open && root.name === Hyprland.focusedMonitor?.name : word === "places" ? places.item?.visible ?? false : Busy.sheet === "config" && Busy.sheetScreen === root.name
                    width: 50; height: 64
                    hoverEnabled: true
                    onContainsMouseChanged: meters.item?.tip.over(way, containsMouse)
                    onClicked: if (word === "find") Hyprland.dispatch('hl.dsp.event("aryshell command")'); else if (word === "places") places.item?.toggle(way); else Busy.toggle("config")
                    Sign { anchors.centerIn: parent; name: way.modelData[0]; size: 30; ink: way.on ? root.c.groundHot : way.containsMouse ? root.c.onGround : root.c.groundMuted }
                }
            }
        }
        Loader { id: places; active: !!root.bar; sourceComponent: Places { t: root.t; c: root.c; bar: root.bar } }

        MouseArea {
            id: song
            readonly property string word: Media.playing ? "pause" : "play on"
            visible: Media.here && root.room > 200
            anchors { right: meters.left; rightMargin: 4 }
            width: Math.min(name.implicitWidth + 74, 640, root.room); height: 64
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            opacity: Media.playing ? 1 : 0.65
            onContainsMouseChanged: meters.item?.tip.over(song, containsMouse)
            onClicked: event => Marks.click("song", event)
            Sheet { visible: song.containsMouse; anchors { fill: parent; topMargin: 8; bottomMargin: 8 } seed: 6; fill: root.c.groundCard }
            Sign { x: 14; anchors.verticalCenter: parent.verticalCenter; name: Media.playing ? "tape" : "pause"; size: 30; ink: root.c.onGround }
            Say { id: name; t: root.t; x: 56; anchors.verticalCenter: parent.verticalCenter; width: song.width - 70; text: Media.title; color: root.c.onGround }
        }
        Loader {
            id: meters
            anchors.right: end.left
            height: 64
            active: !!root.bar
            sourceComponent: Meters { t: root.t; c: root.c; bar: root.bar; tight: root.tight; height: 64 }
        }
        MouseArea {
            id: end
            anchors.right: parent.right
            width: hour.width + day.width + 58; height: 64
            hoverEnabled: true
            enabled: !!root.bar
            onClicked: Busy.toggle("dashboard")
            Say { id: day; t: root.t; x: 14; anchors.verticalCenter: parent.verticalCenter; text: Settings.date(clock.date, "ddd d MMM").toLowerCase(); color: end.containsMouse ? root.c.groundHot : root.c.onGround }
            Row {
                id: hour
                anchors { right: parent.right; rightMargin: 26; verticalCenter: parent.verticalCenter }
                spacing: 8
                Big { id: now; t: root.t; size: 42; text: Settings.hour(clock.date) + ":" + Qt.formatTime(clock.date, "mm"); color: root.c.groundHot }
                Big { visible: text; t: root.t; size: 24; anchors.baseline: now.baseline; text: Settings.half(clock.date); color: root.c.groundHot }
            }
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
