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
            text: "// " + (Switch.level === "themes" ? `${Switch.words[Switch.themes.length] ?? Switch.themes.length} worlds are looking at you`
                : Switch.level === "pictures" ? `${Switch.t.name} · its wallpapers 壁紙` : `${Switch.t.name} · mix`)
        }
        Mono {
            anchors { right: time.left; rightMargin: 20; verticalCenter: parent.verticalCenter }
            color: Switch.note ? "#c6ff00" : "#8a8a8a"
            text: Switch.note || (Switch.level === "pictures" ? `${Switch.pictures.length - 1} in this set`
                : Switch.level === "mix" ? Switch.borrowed : Choice.data.sun ? Sun.text : "")
        }
        Mono { id: time; anchors { right: parent.right; rightMargin: 40; verticalCenter: parent.verticalCenter } text: Qt.formatTime(clock.date, "hh:mm"); color: "#e8e6df"; font { pixelSize: 22; bold: true } }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    // ---- the bands
    Item {
        id: list
        readonly property int first: Math.max(0, Math.min(Switch.sel - 4, Switch.entries.length - 8))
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
                visible: place >= 0 && place < 8 && (on || Switch.level === "themes")
                onPicked: twice => { Switch.choose(index); if (twice) Switch.apply(false) }
            }
        }
    }
    Loader { visible: !root.bands; active: Switch.level === "pictures"; sourceComponent: GazePictures { width: root.width; height: 1440 } }
    Loader { visible: !root.bands; active: Switch.level === "mix"; sourceComponent: GazeMix { width: root.width; height: 1440 } }

    // ---- the keys
    Row {
        visible: !Switch.leaving
        x: 40; y: 1400
        spacing: 34
        Cap { visible: Switch.level !== "mix"; keys: ["↑", "↓"]; says: "meet another" }
        Cap { visible: Switch.level === "mix"; keys: ["↑", "↓"]; says: "a part" }
        Cap { visible: Switch.level === "mix"; keys: ["←", "→"]; says: "take it from another world" }
        Cap { visible: Switch.level === "mix" && Switch.part === "widgets"; keys: ["space"]; says: "switch a chip"; onClicked: Switch.toggle(Switch.t.widgets[Switch.chip]) }
        Cap { visible: Switch.level === "mix"; keys: ["backspace"]; says: "its own again"; onClicked: Switch.take(Switch.part, "") }
        Cap { visible: Switch.level === "mix"; keys: ["s"]; says: "keep"; onClicked: Switch.nameIt() }
        Cap { visible: Switch.level === "themes"; keys: ["1", ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-"][Math.min(10, Switch.entries.length - 1)]]; between: "to"; says: "straight there" }
        Cap { keys: ["enter"]; says: Switch.level === "pictures" ? "hang it up" : "it opens its eyes"; onClicked: Switch.apply(false) }
        Cap { visible: Switch.level === "themes"; keys: ["space"]; says: "hold to see the whole desk" }
        Cap { visible: Switch.level === "pictures"; keys: ["space"]; says: "hold to see it on the whole screen" }
        Cap { visible: Switch.level === "themes"; keys: ["→"]; says: "its wallpapers"; onClicked: Switch.enter("pictures") }
        Cap { visible: Switch.level === "themes" && !Switch.entry.saved; keys: ["r"]; says: "surprise me"; onClicked: Switch.other("random") }
        Cap { visible: Switch.level === "themes" && !!Switch.entry.saved; keys: ["delete"]; says: "forget this mix" }
        Cap { visible: Switch.level === "pictures"; keys: ["s"]; says: "a new one every 30 min: " + (Switch.draft.rotate ? "on" : "off") }
        Cap { visible: Switch.level === "pictures"; keys: ["←"]; says: "back to the themes"; onClicked: Switch.back() }
        Cap { keys: ["esc"]; says: Switch.level === "mix" ? "back to the themes" : "stay"; onClicked: Switch.level === "mix" ? Switch.back() : Switch.close() }
    }
    Row {
        visible: !Switch.leaving
        anchors { right: parent.right; rightMargin: 40 }
        y: 1400
        spacing: 34
        Cap { keys: ["tab"]; says: "another face" }
        Cap { visible: Switch.level === "themes"; keys: ["m"]; says: "mix"; onClicked: Switch.enter("mix") }
    }
}
