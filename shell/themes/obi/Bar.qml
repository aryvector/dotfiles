import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import qs.core
import qs.services
import "Words.js" as Words

// The obi, the paper band around the book. On an empty page it is tall and carries the blurbs; with a window on the
// screen it is a strip of 52. Windows only ever leave room for the strip (`zone` in theme.json), so they never move.
Item {
    id: root
    required property var t
    property var bar: null                // its window, for what it opens
    readonly property color ink: t.dark.onObi
    // The open jacket brings a tall band of its own, so this one folds under it. So it does under the contents and the index.
    readonly property bool bare: !!bar && Windows.bare.includes(bar.screen?.name) && !(Busy.sheet === "dashboard" && Busy.sheetScreen === bar.screen.name)
        && !((turning || Command.open) && Hyprland.focusedMonitor?.name === bar.screen?.name)
    // Down with a cut, so it is never on top of a new window. Up again in a short move: the screen is empty then.
    property real open: bare ? 1 : 0
    Behavior on open { enabled: root.bare && root.visible && Look.motion === "full"; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

    // Hyprland still names the last window after a switch to an empty workspace.
    readonly property var front: Windows.front
    property bool turning: false          // the contents are open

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
        y: (root.height - 52) * (1 - root.open)
        height: 52 + 220 * root.open
        color: root.t.dark.obi
        clip: true

        Item {
            id: strip
            x: 20 + 100 * root.open
            width: parent.width - 2 * x
            height: 52 + 12 * root.open

            Row {
                height: parent.height
                spacing: 28
                Mono {
                    t: root.t
                    anchors.verticalCenter: parent.verticalCenter
                    text: Quickshell.env("USER") + "/index_"
                    color: root.ink
                    font.bold: true
                    MouseArea { anchors { fill: parent; margins: -14 } onClicked: Hyprland.dispatch('hl.dsp.event("aryshell command")') }
                }
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    Repeater {
                        model: Windows.teams
                        Rectangle {
                            id: page
                            required property var modelData
                            required property int index
                            readonly property bool on: index === Windows.current
                            width: Math.max(36, mark.implicitWidth + 16); height: 36
                            color: on ? root.ink : "transparent"
                            Serif {
                                id: mark
                                t: root.t
                                anchors.centerIn: parent
                                text: page.modelData.mark
                                color: page.on ? root.t.dark.obi : root.ink
                                opacity: page.on || page.modelData.windows.length ? 1 : 0.64
                                font.pixelSize: 24
                            }
                            MouseArea {
                                anchors { fill: parent; topMargin: -8; bottomMargin: -8 }
                                onClicked: root.enter(page.modelData)
                                onWheel: event => root.enter(Windows.teams[Windows.current + (event.angleDelta.y < 0 ? 1 : -1)])
                            }
                        }
                    }
                }
                Row {
                    id: heading
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 14
                    Mono {
                        id: app
                        t: root.t
                        visible: text
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, Math.max(0, right.x - 28 - heading.x))
                        text: root.turning ? "contents" : Command.open ? "index" : root.front ? Apps.of(root.front).name : ""
                        color: root.ink
                    }
                    Serif {
                        t: root.t
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, Math.max(0, right.x - 28 - heading.x - x))
                        text: root.turning ? "choosing a chapter" : Command.open ? Command.query || "looking something up" : root.front ? Apps.title(root.front) : "nothing open on this page"
                        color: root.ink
                        font { pixelSize: 22; italic: true }
                    }
                }
            }

            Row {
                id: right
                anchors.right: parent.right
                height: parent.height
                spacing: 28

                component Fact: Row {
                    id: status
                    property string picture       // none: NetMark
                    property string text
                    property real room: 0         // a fixed width, so the band does not twitch with every digit
                    signal clicked(var event)
                    signal wheel(int by)
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8
                    Picto { visible: status.picture; path: status.picture; color: root.ink; anchors.verticalCenter: parent.verticalCenter }
                    Loader { active: !status.picture; visible: active; anchors.verticalCenter: parent.verticalCenter; sourceComponent: NetMark { ink: root.ink; size: 22; thick: 1.5 } }
                    Mono {
                        t: root.t
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(status.room, implicitWidth)
                        text: status.text
                        color: root.ink
                        MouseArea {
                            anchors { fill: parent; topMargin: -14; bottomMargin: -14; leftMargin: -40; rightMargin: -12 }
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: event => status.clicked(event)
                            onWheel: event => status.wheel(event.angleDelta.y > 0 ? 1 : -1)
                        }
                    }
                }
                // The screen is being recorded. First in the row, so nothing moves when it comes; a click ends it.
                Rectangle {
                    visible: Film.on
                    anchors.verticalCenter: parent.verticalCenter
                    width: filmed.x + filmed.width + 12; height: 36
                    color: root.ink
                    Rectangle { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 14; height: 14; radius: 7; color: "#ff4033" }
                    Mono { id: filmed; t: root.t; x: 36; anchors.verticalCenter: parent.verticalCenter; text: Film.time; color: root.t.dark.obi; font.bold: true }
                    MouseArea { anchors { fill: parent; topMargin: -8; bottomMargin: -8 } onClicked: Film.toggle() }
                }
                Row {
                    visible: icons.count > 0
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 10
                    Repeater {
                        id: icons
                        model: SystemTray.items
                        Seal {
                            id: icon
                            required property var modelData
                            t: root.t
                            ink: root.ink
                            ground: root.t.dark.obi
                            width: 28; height: 28
                            app: Apps.ofTray(modelData)
                            visible: modelData.status !== Status.Passive
                            // It asks for something: a line under it.
                            Rectangle { visible: icon.modelData.status === Status.NeedsAttention; anchors { left: parent.left; right: parent.right; top: parent.bottom; topMargin: 3 } height: 3; color: root.ink }
                            MouseArea {
                                anchors { fill: parent; margins: -5 }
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
                Fact {
                    visible: Idle.awake
                    picture: "M2 11c5-7 13-7 18 0c-5 7-13 7-18 0zM8 11a3 3 0 1 0 6 0a3 3 0 1 0-6 0z"
                    text: "awake"
                    onClicked: Idle.setAwake(false)
                }
                Fact {
                    visible: Net.cards.length > 0
                    room: 97
                    text: Net.online ? Net.rate + " mb/s" : "offline"
                    onClicked: networks.toggle(this)
                }
                Fact {
                    visible: Vpn.state !== ""
                    picture: "M11 2.5 18.5 5v5.5c0 4.500-3 7.500-7.500 9-4.500-1.500-7.500-4.500-7.500-9V5z" + (Vpn.state === "connected" ? "M7.5 11l2.5 2.5 4.5-5" : "")
                    text: "vpn " + (({ connected: "on", connecting: "…", disconnecting: "…", error: "blocked" })[Vpn.state] ?? "off")
                    // Never switches it off: one wrong click would show the real address.
                    onClicked: Vpn.state === "disconnected" ? Vpn.connect() : Hyprland.dispatch('hl.dsp.exec_cmd("mullvad-vpn")')
                }
                Fact {
                    visible: !!Audio.speaker
                    picture: "M3 8h4l5-4v14l-5-4H3z" + (Audio.muted ? "M15 8.500l5 5M20 8.500l-5 5" : "M15 7.5a5 5 0 0 1 0 7M17.5 5a8.5 8.5 0 0 1 0 12")
                    room: 33
                    text: Audio.muted ? "off" : String(Audio.volume)
                    onClicked: event => event.button === Qt.RightButton ? outputs.toggle(this) : Audio.mute()
                    onWheel: by => Audio.step(2 * by)
                }
                // With something new in it, the bell is a block of ink. Crossed out while it is told to be quiet.
                Rectangle {
                    id: bell
                    readonly property bool lit: Notifs.unread > 0 && !Notifs.quiet
                    anchors.verticalCenter: parent.verticalCenter
                    width: count.x + count.width + 10; height: 36
                    color: lit ? root.ink : "transparent"
                    Picto {
                        id: bellPicture
                        x: 8; anchors.verticalCenter: parent.verticalCenter
                        path: "M5 16V10a6 6 0 0 1 12 0v6l2 2H3zM9 19.500h4" + (Notifs.quiet ? "M3 3l16 16" : "")
                        color: count.color
                    }
                    Mono { id: count; t: root.t; x: 38; anchors.verticalCenter: parent.verticalCenter; text: Notifs.unread; color: bell.lit ? root.t.dark.obi : root.ink }
                    MouseArea {
                        anchors { fill: parent; topMargin: -8; bottomMargin: -8 }
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: event => event.button === Qt.RightButton ? Notifs.toggleQuiet() : list.toggle(bell)
                    }
                }
                Mono {
                    t: root.t
                    anchors.verticalCenter: parent.verticalCenter
                    text: clock.date.toLocaleDateString(Qt.locale("en_US"), "ddd d MMM").toLowerCase() + " · " + Qt.formatTime(clock.date, "hh:mm")
                    color: root.ink
                    font.bold: true
                    MouseArea { anchors { fill: parent; margins: -14; rightMargin: -20 } acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => Busy.toggle(event.button === Qt.RightButton ? "dashboard" : "config") }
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
        lift: root.bare ? 364 : 52
        onVisibleChanged: if (!visible) item = null
        onItemChanged: if (!item) visible = false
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
        lift: root.bare ? 364 : 52
        onVisibleChanged: if (visible) inner.setSource(what + ".qml", { t: root.t, c: Qt.binding(() => leaf.c), width: 416 }); else inner.source = ""
        // The question comes on top: the leaf grows upward, and no line may move under the mouse.
        Item {
            readonly property real asks: ask.item?.visible ? ask.height + 16 : 0
            width: parent.width; height: inner.height + asks + 72
            Loader { id: ask; active: leaf.visible; x: 40; y: 36; sourceComponent: Ask { t: root.t; width: 416 } }
            Loader { id: inner; x: 40; y: 36 + parent.asks; width: 416 }
        }
    }
    Leaf { id: networks; what: "Networks" }
    Leaf { id: outputs; what: "Outputs" }

    Popout {
        id: list
        t: root.t
        bar: root.bar
        wide: 680
        lift: root.bare ? 364 : 52
        onVisibleChanged: { Notifs.shown = Notifs.shown.filter(note => note.critical); Notifs.readAll() }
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
                    x: 40; y: 24
                    width: 600
                    height: Math.min(contentHeight, 900)
                    clip: true
                    spacing: 12
                    boundsBehavior: Flickable.StopAtBounds
                    model: ScriptModel { values: list.visible ? Notifs.all : [] }
                    delegate: Slip {
                        required property var modelData
                        t: root.t
                        note: modelData
                    }
                }
            }
        }
    }
}
