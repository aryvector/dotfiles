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
    readonly property var windows: Windows.teams[shown]?.windows ?? []

    // What gives way when all of it does not fit: 1, the song, the gaps, the name of the team and its members get shorter; 2, the
    // name is not there; 3, the song is not there. The title takes what is left. Only widths that the answer does not change.
    readonly property int level: bar ? [0, 1, 2].find(n => 24 + brand.implicitWidth + Marks.sum(teams, "bare") + (n < 2 ? Math.min(Marks.sum(teams, "full"), n ? 140 : 190) + 9 : 0) + 36
        + 38 * members(n) + 14 + Math.min(what.implicitWidth + words.implicitWidth, n ? 130 : 460) + 30 + (meters.item?.need(n) ?? 0) + end.width <= width) ?? 3 : 0
    function members(n) { return n && windows.length > 4 ? 4 : Math.min(windows.length, 14) }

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

        Text {
            id: brand
            anchors.verticalCenter: parent.verticalCenter
            rightPadding: 34 - 8
            text: Quickshell.env("USER") + "<font color='" + root.c.accText + "'>/</font>index<font color='" + root.c.accText + "'>_</font>"
            textFormat: Text.StyledText
            color: root.c.fg
            font { family: root.t.fonts.mono; pixelSize: 20; bold: true }
            MouseArea { anchors.fill: parent; onClicked: Hyprland.dispatch('hl.dsp.event("aryshell command")') }
        }

        Row {
            id: teams
            height: parent.height
            Repeater {
                model: Windows.teams
                Slant {
                    id: team
                    required property var modelData
                    required property int index
                    readonly property bool on: index === root.shown
                    readonly property color ink: on ? root.c.black : modelData.windows.length ? root.c.fg : root.c.muted
                    readonly property bool lone: on && modelData.id < 0 && name.visible      // a named one needs no letter beside its name
                    readonly property real bare: number.implicitWidth + (on ? 62 : 26)
                    readonly property real full: on ? name.implicitWidth : 0
                    width: bare + (name.visible ? name.width + (lone ? -number.implicitWidth : 9) : 0)
                    height: 53
                    Rectangle { visible: team.on; anchors { fill: parent; leftMargin: 8; rightMargin: 8 } antialiasing: true; color: root.c.acc }
                    Display {
                        id: number
                        t: root.s
                        x: team.on ? 30 : 13
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !team.lone
                        text: team.modelData.mark
                        color: team.ink
                        font { pixelSize: 28; capitalization: Font.MixedCase }
                    }
                    Display {
                        id: name
                        t: root.s
                        visible: team.on && root.level < 2 && text !== ""
                        x: team.lone ? 30 : number.x + number.width + 9
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, root.level ? 140 : 190)
                        text: Windows.called(team.modelData).replace(/^\d+ ?/, "")
                        elide: Text.ElideRight
                        color: team.ink
                        font { pixelSize: 28; capitalization: Font.MixedCase }
                    }
                    MouseArea { anchors.fill: parent; onClicked: root.enter(team.modelData) }
                }
            }
        }

        Item {
            visible: root.windows.length > 0
            width: 37; height: 53
            Slant { x: 20; width: 3; height: 32; anchors.verticalCenter: parent.verticalCenter; Rectangle { anchors.fill: parent; antialiasing: true; color: root.c.fg } }
        }
        Row {
            height: parent.height
            rightPadding: 14
            Repeater {
                id: signs
                model: { const n = root.members(root.level); return root.windows.slice(0, n < root.windows.length ? n - 1 : n) }
                MouseArea {
                    id: member
                    required property var modelData
                    readonly property bool on: modelData === (root.chosen ?? root.front)
                    readonly property string word: Apps.of(modelData).name.toLowerCase()
                    width: 38; height: 53
                    hoverEnabled: true
                    onContainsMouseChanged: meters.item?.tip.over(member, containsMouse)
                    TraySign { anchors.centerIn: parent; app: Apps.of(member.modelData); ink: root.c.fg; opacity: member.on || member.containsMouse ? 1 : 0.55; scale: 1.1 }
                    Slant { visible: member.on; x: 4; y: 43; width: 28; height: 5; Rectangle { anchors.fill: parent; antialiasing: true; color: root.c.full } }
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
            Mono { t: root.s; visible: root.windows.length > signs.count; width: 38; anchors.verticalCenter: parent.verticalCenter; text: "+" + (root.windows.length - signs.count); align: Text.AlignHCenter; color: root.c.muted; font.bold: true }
        }

        Display {
            id: what
            t: root.s
            transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.2126, 0, 0.1063 * what.height, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
            anchors.verticalCenter: parent.verticalCenter
            text: root.app
            width: Math.min(implicitWidth, 240, Math.max(1, words.room))
            elide: Text.ElideRight
            color: root.c.fg
            font.pixelSize: 24
            MouseArea { anchors { fill: parent; margins: -16; rightMargin: -words.width - 14 } enabled: root.bar && root.front; onClicked: preview.item.toggle(parent) }
            Loader { id: preview; active: root.bar; sourceComponent: Preview { t: root.s; bar: root.bar; w: root.front } }
        }
        Text {
            id: words
            readonly property real room: (root.bar ? right.x : root.width - 24 - end.width) - 24 - left.x - what.x
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 1
            leftPadding: 14
            visible: width > 60
            width: Math.min(implicitWidth, Math.max(1, room - what.width))
            elide: Text.ElideRight
            text: root.title
            textFormat: Text.PlainText
            color: root.c.muted
            font { family: root.t.fonts.mono; pixelSize: 16 }
        }
    }

    Row {
        id: right
        anchors.right: parent.right
        height: 53
        Loader {
            id: meters
            active: root.bar
            visible: active
            sourceComponent: Meters { t: root.s; bar: root.bar; level: root.level }
        }
        Row {
            id: end
            height: 53
            Mono { t: root.s; width: implicitWidth + 22; align: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter; text: Settings.date(clock.date, "ddd d MMM").toLowerCase(); color: root.c.muted; font.pixelSize: 16
                MouseArea { anchors { fill: parent; topMargin: -16; bottomMargin: -16 } enabled: root.bar; onClicked: Busy.toggle("dashboard") }
            }
            BarMark {
                id: gear
                what: "settings"
                visible: root.bar
                from: Qt.resolvedUrl("signs/")
                tip: meters.item?.tip ?? null
                gap: 14
                lit: Look.light ? root.c.deep : root.c.acc
            }
            // The clock on the last slab, with the two stripes of the desktop before it.
            Item {
                width: slab.x + slab.width; height: 53
                Slant { x: 12; width: 30; height: 53; Rectangle { width: 14; height: 53; antialiasing: true; color: root.c.deep } Rectangle { x: 14; width: 9; height: 53; antialiasing: true; color: root.c.fg } }
                Slant { id: slab; x: 35; width: time.implicitWidth + 62; height: 53; Rectangle { width: parent.width + 40; height: 53; antialiasing: true; color: root.c.acc }
                    Display { id: time; t: root.s; x: 30; anchors.verticalCenter: parent.verticalCenter; text: Settings.time(clock.date); color: root.c.black; font.pixelSize: 40 }
                }
                MouseArea { anchors.fill: parent; enabled: root.bar; onClicked: Busy.toggle("dashboard") }
            }
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    // What a right click on a member offers.
    Loader { id: choices; active: root.bar; sourceComponent: Choices { t: root.s; bar: root.bar } }
}
