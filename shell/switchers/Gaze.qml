import QtQuick
import Quickshell
import qs.core
import qs.services

// Gaze: every theme is a band cut from its desktop at true size, at the height of the eyes. The chosen one is open wider.
Item {
    id: root
    readonly property bool still: Themes.now.motion === "none" || Busy.on
    readonly property bool bands: Switch.level === "themes" || Switch.leaving

    // ---- the head
    Item {
        visible: !Switch.leaving
        width: parent.width; height: 64
        Mono { id: site; x: 40; anchors.verticalCenter: parent.verticalCenter; text: Quickshell.env("USER") + "/switch<font color='#c6ff00'>_</font>"; textFormat: Text.StyledText; color: "#e8e6df"; font { pixelSize: 18; bold: true } }
        Mono {
            anchors { left: site.right; leftMargin: 20; verticalCenter: parent.verticalCenter }
            text: "// " + (Switch.level === "themes" ? `${Switch.words[Switch.mine.length] ?? Switch.mine.length} ${Switch.mine.length === 1 ? "world is" : "worlds are"} looking at you`
                : Switch.level === "pictures" ? `${Switch.t.name} · its wallpapers 壁紙` : `${Switch.t.name} · mix`)
        }
        Mono {
            anchors { right: time.left; rightMargin: 20; verticalCenter: parent.verticalCenter }
            color: Switch.note ? "#c6ff00" : "#8a8a8a"
            text: Switch.note || (Switch.level === "pictures" ? `${Switch.pictures.length - 1} in this set`
                : Switch.level === "mix" ? Switch.borrowed : Choice.data.sun ? Sun.text : "")
        }
        Mono { id: time; anchors { right: parent.right; rightMargin: 40; verticalCenter: parent.verticalCenter } text: Settings.time(clock.date); color: "#e8e6df"; font { pixelSize: 22; bold: true } }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    // ---- the bands
    Item {
        id: list
        readonly property int first: Math.max(0, Math.min(Switch.sel - 3, Switch.entries.length - 7))
        visible: root.bands
        width: parent.width; height: 1440
        Repeater {
            model: Switch.entries
            Band {
                required property int index
                readonly property int place: index - list.first
                sheet: root.width
                on: index === Switch.sel
                move: !root.still
                home: 64 + 120 * place + (index > Switch.sel ? 366 : 0)
                visible: place >= 0 && place < 7 && (on || Switch.level === "themes")
                onPicked: twice => { Switch.choose(index); if (twice) Switch.apply(false) }
            }
        }
    }
    Loader { visible: !root.bands; active: Switch.level === "pictures"; sourceComponent: GazePictures { width: root.width; height: 1440 } }
    Loader { visible: !root.bands; active: Switch.level === "mix"; sourceComponent: GazeMix { width: root.width; height: 1440 } }

    // ---- what the chosen one wears, and the keys
    Strip { x: 340; y: 1284; visible: root.bands && !Switch.leaving && Switch.built; reach: root.width - 380; tile: 80; size: 14 }
    Caps { visible: !Switch.leaving; x: 40; y: 1402; scale: Math.min(1, (root.width - 80) / width); transformOrigin: Item.Left }
}
