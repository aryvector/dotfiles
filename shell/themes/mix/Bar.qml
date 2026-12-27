import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.core
import qs.services

// The menu bar of the old computer: the start key, the workspaces as nine windows of a house, what is in front, the song in the
// middle, and at the right what is worth a look, the date and the hour on a lit plate.
Rectangle {
    id: root
    required property var t
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    property var bar: null                // its window, for what it opens; without one it is only a picture
    property int shown: Windows.currentOn(bar?.screen?.name)   // the workspace whose windows are listed
    property var chosen: null             // the window that is lit instead of the focused one
    readonly property var lit: chosen ?? Windows.frontOn(bar?.screen?.name)
    readonly property var team: Windows.teams[shown] ?? null
    readonly property var windows: team?.windows ?? []
    readonly property var others: Windows.teams.filter(team => team.id < 1 || team.id > 9)
    readonly property int room: Math.round(meters.x - icons.x - icons.width)      // for the title and the song

    height: 34
    color: c.bg
    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 2; color: root.c.shade }

    component Key: Rectangle {
        id: key
        property string sign
        signal clicked
        width: 34; height: 34
        color: over.containsMouse ? root.c.ghost : root.c.bg
        border { width: 2; color: root.c.acc }
        Sign { anchors.centerIn: parent; name: key.sign; ink: root.c.fg }
        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: key.clicked() }
    }
    Key { id: start; sign: "list"; onClicked: Hyprland.dispatch('hl.dsp.event("aryshell command")') }

    // A light behind the glass: somebody is in.
    component House: MouseArea {
        id: house
        property var one: null
        property string word
        property string to
        readonly property bool here: !!one && root.team?.id === one.id
        readonly property bool busy: (one?.windows.length ?? 0) > 0
        width: Math.max(36, says.implicitWidth + 20); height: 34
        hoverEnabled: true
        onClicked: Windows.enter(one ?? { to })
        Rectangle { visible: house.here; anchors.fill: plate; anchors.margins: -2; color: root.c.mid }
        Rectangle {
            id: plate
            x: 3; y: 2; width: parent.width - 6; height: 28
            color: house.here ? root.c.fg : house.busy ? root.c.acc : house.containsMouse ? root.c.ghost : root.c.ink
            border { width: house.here || house.busy ? 0 : 2; color: root.c.shade }
            Rectangle { visible: house.busy && !house.here; x: 2; y: 12; width: parent.width - 4; height: 14; color: root.c.lit }
            Rectangle { visible: house.here; anchors.bottom: parent.bottom; width: parent.width; height: 4; color: root.c.mid }
        }
        Mono { id: says; t: root.t; anchors.horizontalCenter: plate.horizontalCenter; y: 3; text: house.word; color: house.here || house.busy ? root.c.ink : root.c.muted }
    }
    Row {
        id: slots
        x: 42
        Repeater { model: 9; House { required property int index; one: Windows.teams.find(team => team.id === index + 1) ?? null; word: index + 1; to: String(index + 1) } }
        Repeater { model: root.others; House { required property var modelData; one: modelData; word: modelData.name || modelData.mark } }
    }

    // The windows here, when there is more than one, and the name of the one in front.
    Row {
        id: icons
        x: slots.x + slots.width + 12
        height: 32
        Repeater {
            model: root.windows.length > 1 ? root.windows.slice(0, 8) : []
            MouseArea {
                id: frame
                required property var modelData
                readonly property bool on: modelData === root.lit
                readonly property string word: Apps.of(modelData).name.toLowerCase()
                width: 34; height: 32
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                onContainsMouseChanged: meters.item?.tip.over(frame, containsMouse)
                onClicked: event => event.button === Qt.LeftButton ? Windows.go(modelData) : event.button === Qt.MiddleButton ? Windows.close(modelData) : choices.item?.ask(modelData, frame)
                TraySign { anchors.centerIn: parent; app: Apps.of(frame.modelData); ink: root.c.fg; opacity: frame.on || frame.containsMouse ? 1 : 0.6 }
                Rectangle { visible: frame.on; x: 5; y: 28; width: 24; height: 4; color: root.c.lit }
            }
        }
        Mono { t: root.t; visible: root.windows.length > 8; height: 32; verticalAlignment: Text.AlignVCenter; text: " +" + (root.windows.length - 8); color: root.c.muted }
    }
    Loader { id: choices; active: !!root.bar; sourceComponent: Choices { t: root.t; c: root.c; bar: root.bar } }
    Rectangle { x: title.x - 12; y: 6; width: 2; height: 20; color: root.c.shade; visible: title.visible }
    Mono {
        id: title
        t: root.t
        x: icons.x + icons.width + 14
        height: 32; verticalAlignment: Text.AlignVCenter
        readonly property real most: (song.visible ? song.x : meters.x) - x - 24
        visible: most > 60
        width: Math.max(1, Math.min(implicitWidth, most))
        text: Command.open ? "choose a gift" : root.lit ? Apps.title(root.lit) || Apps.of(root.lit).name.toLowerCase() : root.windows.length ? "" : "desktop"
        color: root.c.fg
        MouseArea { anchors.fill: parent; enabled: !!root.lit; acceptedButtons: Qt.RightButton; onClicked: choices.item?.ask(root.lit, title) }
    }

    // The song, and how far it is in fourteen steps.
    MouseArea {
        id: song
        readonly property string word: Media.playing ? "pause" : "play on"
        visible: Media.here && root.room > 320
        width: Math.min(name.implicitWidth + 160, 620, Math.max(200, root.room - 120)); height: 32
        x: Math.round(Math.max(icons.x + icons.width + 14, Math.min((root.width - width) / 2, meters.x - width - 24)))
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onContainsMouseChanged: meters.item?.tip.over(song, containsMouse)
        onClicked: event => Marks.click("song", event)
        BarRun { id: run; height: 0; color: "transparent" }
        Sign { x: 4; anchors.verticalCenter: parent.verticalCenter; name: Media.playing ? "note" : "pause"; ink: root.c.mid }
        Mono { id: name; t: root.t; x: 28; height: 32; verticalAlignment: Text.AlignVCenter; width: Math.min(implicitWidth, song.width - 160); text: Media.title; color: root.c.fg }
        Repeater {
            model: 14
            Rectangle { required property int index; readonly property bool on: index < Math.round(run.part * song.width / Math.max(1, run.parent.width) * 14); x: name.x + name.width + 16 + 8 * index; y: on ? 10 : 14; width: 6; height: on ? 12 : 4; color: on ? root.c.mid : root.c.shade }
        }
    }

    Loader {
        id: meters
        anchors.right: end.left
        height: 32
        active: !!root.bar
        sourceComponent: Meters { t: root.t; c: root.c; bar: root.bar; height: 32 }
    }
    Row {
        id: end
        anchors.right: parent.right
        height: 34
        Mono { t: root.t; leftPadding: 12; rightPadding: 14; height: 32; verticalAlignment: Text.AlignVCenter; text: Settings.date(clock.date, "ddd d MMM").toLowerCase(); color: root.c.fg; TapHandler { enabled: !!root.bar; onTapped: Busy.toggle("dashboard") } }
        Rectangle {
            width: hour.implicitWidth + 24; height: 32
            color: root.c.acc
            Mono { id: hour; t: root.t; anchors.centerIn: parent; text: Settings.time(clock.date); color: root.c.onAcc }
            TapHandler { enabled: !!root.bar; onTapped: Busy.toggle("dashboard") }
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
