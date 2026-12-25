import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "skin.js" as Skin
import "words.js" as Words

// The breadcrumb: where you are on the left, the workspaces in the middle, the state of the machine on the right.
// On the screen it brings the taskbar at the lower edge with it, in a window of its own.
Rectangle {
    id: root
    required property var t
    property var bar: null                // its window, for what it opens; without one it is only a picture
    property int shown: Windows.currentOn(bar?.screen?.name)
    readonly property var front: Windows.frontOn(bar?.screen?.name)
    property var way: front ? Words.crumbs(Apps.of(front), front.title) : Windows.teams[shown]?.windows.length ? [] : ["desk"]
    readonly property var s: Skin.of(t, Look.light)

    height: 52
    color: s.bg

    function enter(team) {
        if (team) Windows.enter(team);
    }

    Rectangle { y: 50; width: parent.width; height: 2; color: root.s.fg }

    Mono {
        id: brand
        x: 24
        height: 50
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideNone
        s: root.s
        font { pixelSize: 22; bold: true; letterSpacing: -0.2 }
        textFormat: Text.StyledText
        text: `${Quickshell.env("USER")}<font color="${root.s.accText}">/</font>index<font color="${root.s.accText}">_</font>`
        MouseArea { anchors.fill: parent; enabled: !!root.bar; onClicked: Hyprland.dispatch('hl.dsp.event("aryshell command")') }
    }
    Crumbs {
        anchors { left: brand.right; leftMargin: 22; verticalCenter: brand.verticalCenter }
        s: root.s
        size: 16
        most: spaces.x - x - 30
        parts: ["", Windows.teams[root.shown] ? Windows.called(Windows.teams[root.shown]) : "desk", ...root.way].filter((part, i, all) => i === 0 || part && !(part === "desk" && all.length > 3))
    }
    Row {
        id: spaces
        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: brand.verticalCenter }
        spacing: 6
        Repeater {
            model: Windows.teams
            Rectangle {
                id: space
                required property var modelData
                required property int index
                readonly property bool on: index === root.shown
                width: label.implicitWidth + 22; height: 30
                color: "transparent"
                border { width: on ? 1 : 0; color: root.s.acc }
                Mono {
                    id: label
                    anchors.centerIn: parent
                    s: root.s
                    color: space.on ? root.s.accText : space.modelData.windows.length ? root.s.fg : root.s.muted
                    text: Windows.called(space.modelData)
                }
                MouseArea {
                    anchors { fill: parent; topMargin: -10; bottomMargin: -10; leftMargin: -3; rightMargin: -3 }
                    onClicked: root.enter(space.modelData)
                }
            }
        }
    }
    Status {
        id: status
        room: status.parent.width - 24 - spaces.x - spaces.width - 40
        anchors { right: parent.right; rightMargin: 24; verticalCenter: brand.verticalCenter }
        s: root.s
        bar: root.bar
    }

    LazyLoader {
        active: !!root.bar
        PanelWindow {
            id: below
            readonly property real unit: Math.min(screen.height / 1440, screen.width / 2000)
            screen: root.bar.screen
            visible: root.visible
            anchors { left: true; right: true; bottom: true }
            implicitHeight: 56 * unit
            exclusiveZone: Math.round(56 * unit)
            color: "transparent"
            WlrLayershell.namespace: "aryshell-dock"
            Dock { width: below.width / below.unit; height: 56; scale: below.unit; transformOrigin: Item.TopLeft; s: root.s; bar: below }
        }
    }
}
