import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services

Rectangle {
    id: root
    required property var t
    property int shown: Windows.current   // the team whose members are listed
    readonly property var front: Windows.front
    property string title: Command.open ? "super + space" : Apps.title(front)
    property string app: Command.open ? "command" : front ? Apps.of(front).name : "main menu"
    property var bar: null                // its window, for what it opens; without one it is only a picture
    property var chosen: null             // the member that is lit instead of the focused window
    readonly property var c: t.dark
    readonly property real titleWidth: words.width + 24

    height: 56
    color: c.bg

    function enter(team) {
        if (team) Windows.enter(team);
    }

    Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 3; color: root.c.fg }

    Row {
        x: 24
        height: 53
        spacing: 24

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Quickshell.env("USER") + "<font color='" + root.c.acc + "'>/</font>index<font color='" + root.c.acc + "'>_</font>"
            textFormat: Text.StyledText
            color: root.c.fg
            font { family: root.t.fonts.mono; pixelSize: 20; bold: true }
            MouseArea { anchors.fill: parent; onClicked: Hyprland.dispatch('hl.dsp.event("aryshell command")') }
        }

        Row {
            id: teams
            anchors.verticalCenter: parent.verticalCenter
            leftPadding: 12
            spacing: 6
            Repeater {
                model: Windows.teams
                Slant {
                    id: team
                    required property var modelData
                    required property int index
                    readonly property bool on: index === root.shown
                    readonly property color ink: on ? root.c.bg : modelData.windows.length ? root.c.fg : root.c.muted
                    width: Math.max(40, label.implicitWidth + 24)
                    height: 36
                    Rectangle {
                        anchors.fill: parent
                        antialiasing: true
                        color: team.on ? root.c.acc : "transparent"
                        border { width: team.on ? 0 : 2; color: team.ink }
                    }
                    Display {
                        id: label
                        t: root.t
                        anchors.centerIn: parent
                        text: team.on && team.modelData.name !== team.modelData.mark ? team.modelData.mark + " " + team.modelData.name : team.modelData.mark
                        color: team.ink
                        font { pixelSize: 24; capitalization: Font.MixedCase }
                    }
                    MouseArea {
                        anchors { fill: parent; topMargin: -8; bottomMargin: -8 }
                        onClicked: root.enter(team.modelData)
                        onWheel: event => root.enter(Windows.teams[Windows.current + (event.angleDelta.y < 0 ? 1 : -1)])
                    }
                }
            }
        }

        Slant {
            anchors.verticalCenter: parent.verticalCenter
            visible: members.count
            width: 3
            height: 36
            Rectangle { anchors.fill: parent; antialiasing: true; color: root.c.fg }
        }
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            Repeater {
                id: members
                model: Windows.teams[root.shown]?.windows ?? []
                Emblem {
                    required property var modelData
                    t: root.t
                    w: modelData
                    on: modelData === (root.chosen ?? root.front)
                    MouseArea {
                        anchors { fill: parent; topMargin: -10; bottomMargin: -10 }
                        onClicked: Hyprland.dispatch(`hl.dsp.focus({ window = "address:0x${parent.modelData.address}" })`)
                    }
                }
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.app
            textFormat: Text.PlainText
            color: root.c.fg
            font { family: root.t.fonts.mono; pixelSize: 16 }
            MouseArea { anchors { fill: parent; margins: -16; rightMargin: -root.titleWidth } enabled: root.bar && root.front; onClicked: preview.item.toggle(parent) }
            Loader { id: preview; active: root.bar; sourceComponent: Preview { t: root.t; bar: root.bar; w: root.front } }
        }
        Text {
            id: words
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, Math.max(0, right.x - 24 - parent.x - x))
            elide: Text.ElideRight
            leftPadding: -14
            text: root.title ? "· " + root.title : ""
            textFormat: Text.PlainText
            color: root.c.muted
            font { family: root.t.fonts.mono; pixelSize: 14 }
        }
    }

    Row {
        id: right
        anchors { right: parent.right; rightMargin: 24 }
        height: 53
        spacing: 18
        Loader {
            anchors.verticalCenter: parent.verticalCenter
            active: root.bar
            visible: active
            sourceComponent: Meters { t: root.t; bar: root.bar }
        }
        Slant {
            width: time.implicitWidth
            height: 53
            Display {
                id: time
                t: root.t
                anchors.centerIn: parent
                text: Qt.formatTime(clock.date, "hh:mm")
                color: root.c.fg
                font.pixelSize: 36
            }
            MouseArea { anchors.fill: parent; enabled: root.bar; onClicked: Busy.toggle("dashboard") }
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
