import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import qs.core
import qs.services

// The top bar: the map of every workspace, the window in front, the tray and the clock. The status line at the bottom
// belongs to it, in a window of its own.
Rectangle {
    id: root
    required property var t
    property var bar: null                // its window; without one it is only a picture
    readonly property var k: Object.assign({}, t, { c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark })
    readonly property var c: k.c
    // Hyprland still names the last window after a switch to an empty workspace.
    readonly property var front: Windows.front
    readonly property var team: Windows.teams[Windows.current] ?? null

    height: 64
    color: c.bg

    function enter(team) {
        if (team) Windows.enter(team);
    }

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
    Loader { active: !!root.bar; sourceComponent: StatusLine { k: root.k; bar: root.bar; front: root.front; team: root.team; shown: root.visible } }

    Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 1; color: root.c.line }

    Row {
        id: left
        x: 24
        height: 63
        spacing: 28
        Mono {
            k: root.k
            anchors.verticalCenter: parent.verticalCenter
            text: Quickshell.env("USER") + `<font color="${root.c.accText}">/</font>index<font color="${root.c.accText}">_</font>`
            textFormat: Text.StyledText
            font { pixelSize: 22; bold: true; letterSpacing: -0.22 }
            MouseArea { anchors { fill: parent; margins: -12 } onClicked: Hyprland.dispatch(`hl.dsp.event("aryshell command")`) }
        }
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 1; height: 32; color: root.c.line }
        Mini { k: root.k; front: root.front; height: 63; onEnter: team => root.enter(team) }
    }

    // In the middle of the screen, or as near to it as the map leaves room.
    Row {
        id: title
        readonly property real from: left.x + left.width + 28
        readonly property real room: Math.min(900, right.x - 28 - from)
        x: Math.max(from, Math.min(right.x - 28 - width, (parent.width - width) / 2))
        height: 63
        spacing: 12
        visible: room > 200
        Emblem { visible: root.front; k: root.k; w: root.front; width: 36; height: 36; anchors.verticalCenter: parent.verticalCenter }
        Mono { id: app; k: root.k; anchors.verticalCenter: parent.verticalCenter; text: root.front ? Apps.of(root.front).name.toLowerCase() : "desktop"; font { pixelSize: 18; bold: true } }
        Mono {
            k: root.k
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, Math.max(0, title.room - app.width - space.width - (root.front ? 72 : 24)))
            text: Command.open ? "launcher open · super+space" : root.front ? Apps.title(root.front) : "no window on this workspace"
            color: root.c.muted
            font.pixelSize: 18
        }
        Tag { id: space; k: root.k; anchors.verticalCenter: parent.verticalCenter; hollow: true; text: "ws " + (root.team?.mark ?? "?") }
    }

    Row {
        id: right
        anchors { right: parent.right; rightMargin: 24 }
        height: 63
        spacing: 22
        // The screen is being recorded. First in the row, so nothing else moves when it comes; a click ends it.
        Rectangle {
            visible: Film.on && !!root.bar
            anchors.verticalCenter: parent.verticalCenter
            width: filmed.width + 24; height: 32
            color: stop.containsMouse ? root.c.lit : "transparent"
            border { width: 1; color: "#ff4033" }
            Row {
                id: filmed
                anchors.centerIn: parent
                spacing: 10
                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 12; height: 12; radius: 6; color: "#ff4033" }
                Mono { k: root.k; anchors.verticalCenter: parent.verticalCenter; text: "rec"; color: root.c.muted; font.pixelSize: 16 }
                Mono { k: root.k; anchors.verticalCenter: parent.verticalCenter; text: Film.time; font { pixelSize: 16; bold: true } }
            }
            MouseArea { id: stop; anchors { fill: parent; topMargin: -15; bottomMargin: -15 } hoverEnabled: true; onClicked: Film.toggle() }
        }
        Row {
            anchors.verticalCenter: parent.verticalCenter
            visible: icons.count > 0 && !!root.bar
            spacing: 10
            Repeater {
                id: icons
                model: root.bar ? SystemTray.items : []
                Emblem {
                    id: icon
                    required property var modelData
                    k: root.k
                    bare: true
                    width: 28; height: 28
                    app: Apps.ofTray(modelData)
                    visible: modelData.status !== Status.Passive
                    Rectangle { visible: icon.modelData.status === Status.NeedsAttention; x: 22; y: 0; width: 6; height: 6; color: root.c.warn }
                    MouseArea {
                        anchors { fill: parent; topMargin: -14; bottomMargin: -14; leftMargin: -5; rightMargin: -5 }
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        onClicked: event => {
                            const item = icon.modelData;
                            if (event.button === Qt.MiddleButton) return item.secondaryActivate();
                            if (event.button === Qt.LeftButton && !item.onlyMenu) return item.activate();
                            if (!item.hasMenu) return;
                            const same = trayMenu.item === item;
                            trayMenu.visible = false;
                            if (same) return;
                            trayMenu.item = item;
                            trayMenu.toggle(icon);
                        }
                        onWheel: event => icon.modelData.scroll(event.angleDelta.y, false)
                    }
                }
            }
        }
        // Lit with something new, amber when one of them is critical, crossed out while it is told to be quiet.
        Item {
            id: bell
            readonly property bool alarm: Notifs.all.some(note => note.critical && !note.read)
            width: signs.width; height: 63
            Row {
            id: signs
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            Image {
                width: 28; height: 28
                sourceSize: Qt.size(28, 28)
                source: root.t.dir + "icons/bell-bare" + (Look.light ? "-light" : "") + ".svg"
                Rectangle { visible: Notifs.quiet; anchors.centerIn: parent; width: 32; height: 2; rotation: -45; antialiasing: true; color: root.c.muted }
            }
            Mono {
                k: root.k
                anchors.verticalCenter: parent.verticalCenter
                text: Notifs.quiet ? "quiet" : Notifs.unread
                color: Notifs.quiet || !Notifs.unread ? root.c.muted : bell.alarm ? root.c.warn : root.c.accText
                font { pixelSize: 16; bold: !Notifs.quiet }
            }
            }
            MouseArea {
                anchors { fill: parent; leftMargin: -8; rightMargin: -8 }
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: event => event.button === Qt.RightButton ? Notifs.toggleQuiet() : list.toggle(bell)
            }
        }
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 1; height: 32; color: root.c.line }
        Mono { k: root.k; anchors.verticalCenter: parent.verticalCenter; text: clock.date.toLocaleDateString(Qt.locale("en_US"), "ddd d MMM").toLowerCase(); color: root.c.muted; font.pixelSize: 16 }
        Mono { k: root.k; anchors.verticalCenter: parent.verticalCenter; text: Qt.formatTime(clock.date, "hh:mm"); font { pixelSize: 24; bold: true; letterSpacing: 0.48 }
            MouseArea { anchors { fill: parent; margins: -16 } enabled: !!root.bar; onClicked: Busy.toggle("dashboard") } }
    }
    // Minutes: nothing in the bar moves every second beside a window. The desktop's own clock has the seconds.
    SystemClock { id: clock; precision: SystemClock.Minutes }

    Popout {
        id: trayMenu
        property var item: null
        k: root.k
        bar: root.bar
        title: "// " + (item ? Apps.ofTray(item).name.toLowerCase() : "")
        onVisibleChanged: if (!visible) item = null
        onItemChanged: if (!item) visible = false
        Loader {
            width: parent.width
            active: !!trayMenu.item?.menu
            sourceComponent: TrayMenu { k: root.k; menu: trayMenu.item.menu; onDone: trayMenu.visible = false }
        }
    }
    Popout {
        id: list
        k: root.k
        bar: root.bar
        wide: 562
        title: "// notifications"
        onVisibleChanged: { Notifs.shown = Notifs.shown.filter(note => note.critical); Notifs.readAll() }
        Column {
            width: parent.width
            spacing: 12
            Row {
                spacing: 10
                Btn { k: root.k; text: "do not disturb: " + (Notifs.quiet ? "on" : "off"); on: Notifs.quiet; onClicked: Notifs.toggleQuiet() }
                Btn { k: root.k; visible: Notifs.all.length > 0; text: `clear all ${Notifs.all.length}`; onClicked: Notifs.clear() }
            }
            Item {
                visible: !Notifs.all.length
                width: parent.width; height: 96
                Dash { k: root.k; width: parent.width }
                Mono { k: root.k; y: 22; text: "nothing needs you"; font { pixelSize: 18; bold: true } }
                Mono { k: root.k; y: 52; text: "what arrives is kept here until you clear it"; color: root.c.muted }
            }
            ListView {
                id: notes
                width: parent.width
                height: Math.min(contentHeight, 1100)
                visible: count
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: ScriptModel { values: list.visible ? Notifs.all : [] }
                delegate: Notice { required property var modelData; k: root.k; note: modelData; dated: true }
            }
        }
    }
}
