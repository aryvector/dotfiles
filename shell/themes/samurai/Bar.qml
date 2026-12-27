import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.core
import qs.services
import "kit.js" as Kit
import "skin.js" as Skin

// One black band like the edge of a film, parted by cuts that lean as the sword does. The workspace on the screen is a hot slab
// that hangs over the edge; one with windows is a figure, an empty one a notch.
Item {
    id: root
    required property var t
    property var bar: null                // its window, for what it opens; without one it is only a picture
    property int shown: Windows.currentOn(bar?.screen?.name)
    readonly property var front: Windows.frontOn(bar?.screen?.name)
    readonly property var s: Skin.of(t, Look.light)
    readonly property var here: Windows.teams[shown] ?? null
    // One to nine always have their place, then the named ones.
    readonly property var spaces: [...Array.from({ length: 9 }, (_, i) => Windows.teams.find(team => team.id === i + 1) ?? { id: i + 1, to: String(i + 1), windows: [] }),
        ...Windows.teams.filter(team => !(team.id >= 1 && team.id <= 9))]
    height: 60

    Rectangle { width: parent.width; height: 52; color: root.s.bar }
    Rectangle { y: 48; width: parent.width; height: root.s.light ? 2 : 1.6; color: root.s.rim }

    component Cut: Item {
        width: 20; height: 52
        Lean { x: 0; y: 7; width: 20; height: 37; by: 18; fill: root.s.line }
    }

    Row {
        id: left
        Item {
            width: brand.width + 52; height: 52
            Mono { id: brand; x: 26; base: 33; s: root.s; elide: Text.ElideNone; font { pixelSize: 17; bold: true } textFormat: Text.StyledText; text: `${Quickshell.env("USER")}/index<font color="${root.s.light ? root.s.caret : "#c6ff00"}">_</font>` }
            MouseArea { anchors.fill: parent; enabled: !!root.bar; onClicked: Hyprland.dispatch('hl.dsp.event("aryshell command")') }
        }
        Repeater {
            model: ScriptModel { values: root.spaces; objectProp: "to" }
            Item {
                id: space
                required property var modelData
                readonly property bool on: !!root.here && modelData.to === root.here.to
                readonly property bool used: modelData.windows.length > 0
                readonly property string word: modelData.id >= 1 && modelData.id <= 99 ? modelData.id : Windows.called(modelData, true)
                readonly property real wide: word.length > 1 ? name.implicitWidth : 14
                z: on ? 1 : 0
                width: on ? 52 + wide : used ? 22 + wide : 20
                height: 52
                Lean { visible: space.on; x: -4; width: space.width; height: 55; by: 15; fill: Kit.C.red; tail: Kit.C.red2; tailed: 8; ink: Kit.C.black }
                Big { id: name; visible: space.on || space.used; s: root.s; mid: space.on ? space.width / 2 - 5 : space.width / 2; base: space.on ? 37 : 35; elide: Text.ElideNone; color: space.on ? Kit.C.white : root.s.fg; font { family: root.s.number; pixelSize: space.on ? 31 : 25; letterSpacing: 0 } text: space.word }
                Lean { visible: !space.on && !space.used; x: 5; y: 22; width: 9; height: 10; by: 3; fill: at.containsMouse ? root.s.accText : root.s.rest }
                MouseArea { id: at; anchors.fill: parent; enabled: !!root.bar; hoverEnabled: true; onClicked: Windows.enter(space.modelData) }
            }
        }
        Item { width: 12; height: 1 }
        Cut {}
    }
    Mono {
        x: left.width + 14; base: 33
        width: Math.min(implicitWidth, (song.visible ? song.x : status.x) - x - 24)
        s: root.s
        color: root.s.muted
        font.pixelSize: 15
        text: !root.front ? "desktop" : Kit.title(Apps.of(root.front), Apps.title(root.front)) || Apps.of(root.front).name.toLowerCase()
    }

    // The song in the middle; its line is the cord. It goes where there is no room.
    Item {
        id: song
        readonly property real most: Math.min(root.width - status.width - 26, root.width / 2 + 340) - x
        x: Math.max(left.width + 150, Math.min(root.width / 2 - 250, status.x - 640))
        width: 590; height: 52
        visible: Media.here && status.x - x > 300
        readonly property bool long: status.x - x > 610
        opacity: Media.playing ? 1 : 0.5
        Sign { y: 17; width: 18; height: 18; name: "note"; ink: root.s.acc }
        Mono { id: title; x: 28; base: 33; width: Math.min(implicitWidth, song.long ? 230 : 240); s: root.s; font { pixelSize: 15; bold: true } text: Media.title }
        Mono { x: title.x + title.width + 12; base: 33; visible: song.long && width > 30; width: Math.min(implicitWidth, 268 - x); s: root.s; color: root.s.muted; font.pixelSize: 15; text: Media.artist }
        MouseArea { width: 270; height: 52; enabled: !!root.bar; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? Busy.toggle("dashboard") : Media.toggle() }
        Rope { visible: song.long; x: 280; y: 18; width: 234; thick: 9; s: root.s }
        Mono { visible: song.long; x: 530; base: 33; s: root.s; color: root.s.muted; font.pixelSize: 15; text: Media.time.replace(/^paused\s+0?|^0/, "").split(" / ")[0] }
    }

    Status { id: status; anchors { right: parent.right; rightMargin: 26 } s: root.s; bar: root.bar }
}
