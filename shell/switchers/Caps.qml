import QtQuick
import qs.services

// The keys at the foot. They are the same in every face, so they are written once.
Row {
    id: root
    property color ink: "#e8e6df"
    property color sub: "#8a8a8a"
    property string family: "JetBrains Mono"
    property real size: 15
    readonly property bool mixes: Switch.level === "mix"
    readonly property bool walls: Switch.level === "pictures"
    component Key: Cap { ink: root.ink; sub: root.sub; family: root.family; size: root.size }
    spacing: 28
    // One sign for all four where they do the same.
    readonly property bool alike: Switch.arrows[0] === Switch.arrows[1]
    Key { visible: !root.alike; keys: ["↑", "↓"]; says: Switch.arrows[0] }
    Key { keys: root.alike ? ["↑", "↓", "←", "→"] : ["←", "→"]; says: Switch.arrows[1] }
    Key { visible: !root.mixes; keys: ["c"]; says: "cursor"; onClicked: Switch.point(Switch.cursor + 1) }
    Key { keys: ["l"]; says: "light or dark"; onClicked: Switch.setLight(Switch.draft.look === "light" ? 0 : 1) }
    Key { visible: root.mixes && Switch.part === "widgets"; keys: ["space"]; says: "switch it"; onClicked: Switch.toggle(Switch.t.widgets[Switch.chip]) }
    Key { visible: root.mixes; keys: ["backspace"]; says: "its own again"; onClicked: Switch.take(Switch.part, "") }
    Key { visible: root.mixes; keys: ["s"]; says: "keep this mix"; onClicked: Switch.nameIt() }
    Key { keys: ["m"]; says: root.mixes ? "back" : "mix"; onClicked: root.mixes ? Switch.back() : Switch.enter("mix") }
    Key { keys: ["w"]; says: root.walls ? "back" : "wallpapers, large"; onClicked: root.walls ? Switch.back() : Switch.enter("pictures") }
    Key { visible: root.walls; keys: ["+"]; says: "add one"; onClicked: Switch.add() }
    Key { visible: root.walls; keys: ["s"]; says: "a new one every 30 min: " + (Switch.draft.rotate ? "on" : "off") }
    Key { visible: !root.mixes; keys: ["space"]; says: "hold: whole screen" }
    Key { visible: Switch.level === "themes" && !Switch.entry.saved; keys: ["r"]; says: "surprise me"; onClicked: Switch.other("random") }
    Key { visible: Switch.level === "themes" && !!Switch.entry.saved; keys: ["delete"]; says: "forget this mix" }
    Key { visible: Switch.level === "themes"; keys: ["t"]; says: "which themes"; onClicked: Switch.choosing() }
    Key { keys: ["tab"]; says: "another switcher" }
    Key { keys: ["enter"]; says: "wear it"; onClicked: Switch.apply(false) }
    Key { keys: ["esc"]; says: root.mixes ? "back" : "stay"; onClicked: root.mixes ? Switch.back() : Switch.close() }
}
