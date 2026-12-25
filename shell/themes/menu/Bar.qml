import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.core
import qs.services
import "skin.js" as Skin

Rectangle {
    id: root
    required property var t
    property int shown: Windows.currentOn(bar?.screen?.name)   // the team whose members are listed
    readonly property var front: Windows.frontOn(bar?.screen?.name)
    property string title: Command.open ? "super + space" : Apps.title(front)
    property string app: Command.open ? "command" : front ? Apps.of(front).name : "main menu"
    property var bar: null                // its window, for what it opens; without one it is only a picture
    property var chosen: null             // the member that is lit instead of the focused window
    readonly property var s: Skin.of(t, Look.light)
    readonly property var c: s.now
    readonly property real titleWidth: words.width + 24

    readonly property real start: left.x + what.x + what.width        // where the title begins

    height: 56
    color: c.bg

    function enter(team) {
        if (team) Windows.enter(team);
    }

    Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 3; color: root.c.fg }

    Row {
        id: left
        x: 24
        height: 53
        spacing: 24

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Quickshell.env("USER") + "<font color='" + root.c.accText + "'>/</font>index<font color='" + root.c.accText + "'>_</font>"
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
                    readonly property color ink: on ? root.c.black : modelData.windows.length ? root.c.fg : root.c.muted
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
                        t: root.s
                        anchors.centerIn: parent
                        text: Windows.called(team.modelData, !team.on)
                        color: team.ink
                        font { pixelSize: 24; capitalization: Font.MixedCase }
                    }
                    MouseArea {
                        anchors { fill: parent; topMargin: -8; bottomMargin: -8 }
                        onClicked: root.enter(team.modelData)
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
                    id: member
                    required property var modelData
                    t: root.s
                    w: modelData
                    on: modelData === (root.chosen ?? root.front)
                    MouseArea {
                        anchors { fill: parent; topMargin: -10; bottomMargin: -10 }
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        onClicked: event => {
                            if (event.button === Qt.LeftButton) return Windows.go(member.modelData);
                            if (event.button === Qt.MiddleButton) return Windows.close(member.modelData);
                            const same = choices.item?.visible && choices.item.w === member.modelData;
                            if (!choices.item || same) return choices.item ? choices.item.visible = false : undefined;
                            choices.item.visible = false;
                            choices.item.w = member.modelData;
                            choices.item.toggle(member);
                        }
                    }
                }
            }
        }

        Text {
            id: what
            anchors.verticalCenter: parent.verticalCenter
            text: root.app
            textFormat: Text.PlainText
            color: root.c.fg
            font { family: root.t.fonts.mono; pixelSize: 16 }
            MouseArea { anchors { fill: parent; margins: -16; rightMargin: -root.titleWidth } enabled: root.bar && root.front; onClicked: preview.item.toggle(parent) }
            Loader { id: preview; active: root.bar; sourceComponent: Preview { t: root.s; bar: root.bar; w: root.front } }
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
            // The title keeps room for some forty letters, the song takes what is left.
            sourceComponent: Meters { t: root.s; bar: root.bar; room: root.width - 24 - 18 - end.width - 24 - root.start - Math.min(words.implicitWidth, 380) - 30 }
        }
        Row {
            id: end
            height: 53
            spacing: 14
            Mono { t: root.s; anchors.verticalCenter: parent.verticalCenter; text: Settings.date(clock.date, "ddd d MMM").toLowerCase(); color: root.c.muted; font.pixelSize: 16
                MouseArea { anchors { fill: parent; topMargin: -16; bottomMargin: -16 } enabled: root.bar; onClicked: Busy.toggle("dashboard") }
            }
            Emblem {
                visible: root.bar
                anchors.verticalCenter: parent.verticalCenter
                t: root.s
                app: ({ emblem: "settings", name: "config" })
                on: Busy.sheet === "config"
                MouseArea { anchors { fill: parent; margins: -10; leftMargin: -7; rightMargin: -7 } onClicked: Busy.toggle("config") }
            }
            Slant {
                width: time.implicitWidth
                height: 53
                Display {
                    id: time
                    t: root.s
                    anchors.centerIn: parent
                    text: Settings.time(clock.date)
                    color: root.c.fg
                    font.pixelSize: 36
                }
                MouseArea { anchors { fill: parent; leftMargin: -7; rightMargin: -24 } enabled: root.bar; onClicked: Busy.toggle("dashboard") }
            }
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    // What a right click on a member offers.
    Loader { id: choices; active: root.bar; sourceComponent: Choices { t: root.s; bar: root.bar } }
}
