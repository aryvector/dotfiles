import QtQuick
import qs.core
import qs.services

// The mixing desk of on air: a strip for each part. Six have a dial with a step for every theme, then a switch, pads and a fader.
Item {
    id: root
    readonly property var t: Switch.t
    readonly property int count: Switch.themes.length
    readonly property var others: Switch.rows.slice(0, 6).map(row => ({ key: row.key, from: Switch.giver(row.key) })).filter(({ from }) => from && from.id !== t.id)
    // What the picture of the theme does not show, as a sentence.
    readonly property string differs: {
        const name = from => `<font color="#c6ff00">${from.name}</font>`;
        const says = { window: n => `you will move between windows the ${n} way`, icons: n => `the icons will be those of ${n}`, clock: n => `the clock will be the one from ${n}`,
            sounds: n => `the sounds will come from ${n}`, cursor: n => `the pointer will be the one of ${n}`, fetch: n => `a new terminal will greet you like ${n}` };
        const all = others.map(({ key, from }) => says[key](name(from)));
        if (!all.length) return "Nothing: every strip is its own, so this is the desktop you get.";
        const count = Switch.words[all.length], last = all.pop();
        return `A mix cannot be shown before the take, because it is not running yet. ${count[0].toUpperCase() + count.slice(1)} thing${all.length ? "s" : ""} will differ from the picture on the left: ${all.length ? all.join(", ") + ", and " : ""}${last}.`;
    }
    component Head: Column {
        property string says
        Mono { text: parent.says; height: 24; font.pixelSize: 14 }
        Dashes { width: parent.width }
        Item { width: 1; height: 12 }
    }

    Monitor {
        x: 60; y: 100
        width: 800
        title: Switch.number(root.t) + " " + root.t.name
        says: "as it comes"
        source: Switch.still(root.t.id).url; ground: root.t.dark?.bg ?? "#0e0e0e"
    }
    Column {
        x: 930; y: 100
        width: 700
        Head { width: 700; says: "// what this picture cannot show" }
        Serif { width: 700; wrapMode: Text.Wrap; textFormat: Text.StyledText; text: root.differs; lineHeightMode: Text.FixedHeight; lineHeight: 32; font.pixelSize: 20 }
        Mono { topPadding: 16; text: "the readout at the foot of each strip is a real picture of that part." }
    }
    Column {
        x: 1700; y: 100
        width: 800
        Head { width: 800; says: "// scenes: mixes you kept" }
        Grid {
            columns: 2
            spacing: 12
            Repeater {
                model: 4
                Rectangle {
                    id: scene
                    required property int index
                    readonly property var kept: Switch.draft.saved[index]
                    width: 394; height: 62
                    color: "#0e0e0e"
                    border { width: kept ? 2 : 1; color: kept ? "#555555" : "#2a2a2a" }
                    Row {
                        x: 14; height: parent.height
                        spacing: 12
                        Cap { anchors.verticalCenter: parent.verticalCenter; keys: ["f" + (scene.index + 1)] }
                        Mono { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 150); elide: Text.ElideRight; text: scene.kept?.name ?? "empty"; color: scene.kept ? "#e8e6df" : "#8a8a8a" }
                    }
                    Mono { visible: !!scene.kept; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } width: 150; elide: Text.ElideRight; horizontalAlignment: Text.AlignRight; font.pixelSize: 14; text: scene.kept ? Switch.made(scene.kept) : "" }
                    TapHandler { enabled: !!scene.kept; onTapped: Switch.wear(scene.kept) }
                }
            }
        }
        Mono { topPadding: 22; width: 800; elide: Text.ElideLeft; textFormat: Text.StyledText; text: (Switch.naming ? Switch.name.replace(/&/g, "&amp;").replace(/</g, "&lt;") : "") + "<font color='#c6ff00'>_</font>"; color: "#e8e6df"; font { pixelSize: 34; bold: true } }
        Item { width: 1; height: 10 }
        Cap { keys: [Switch.naming ? "enter" : "s"]; says: (Switch.naming ? "store this desk under that name" : "store this desk under a name") + "  ·  a scene becomes a source in the room"; onClicked: Switch.naming ? Switch.keep() : Switch.nameIt() }
        Item { width: 1; height: 18 }
        Rectangle {
            width: 800; height: 62
            color: "#0e0e0e"
            border { width: 2; color: root.others.length ? "#e8e6df" : "#555555" }
            Cap { x: 14; anchors.verticalCenter: parent.verticalCenter; keys: ["shift", "backspace"]; says: " its own: all six dials back, in one key" }
            TapHandler { onTapped: Switch.ownAgain() }
        }
    }

    // ---- the strips
    Repeater {
        model: Switch.rows
        Rectangle {
            id: strip
            required property var modelData
            required property int index
            readonly property string key: modelData.key
            readonly property bool aimed: index === Switch.row
            readonly property var from: index < 6 ? Switch.giver(key) : null
            readonly property int at: from ? Switch.themes.findIndex(t => t.id === from.id) : -1
            readonly property bool foreign: !!from && from.id !== root.t.id
            readonly property var widgets: root.t.widgets ?? []
            readonly property int lit: widgets.filter(w => !Switch.draft.hidden.includes(w)).length
            x: 60 + index * 272.75; y: 640
            width: 258; height: 732
            color: "#151515"
            border { width: aimed ? 2 : 1; color: aimed ? "#c6ff00" : "#2a2a2a" }
            TapHandler { onTapped: Switch.row = strip.index }
            Row {
                x: 20; y: 18
                spacing: 10
                Mono { text: strip.index + 1; font.pixelSize: 18 }
                Mono { text: strip.modelData.name; color: strip.aimed ? "#c6ff00" : "#e8e6df"; font { pixelSize: 18; bold: true } }
            }
            Mono {
                x: 20; y: 46; width: 218; wrapMode: Text.Wrap; font.pixelSize: 14
                text: ({ window: "how you move between windows", icons: "bar, switcher and launcher", clock: "the big one on the desk", sounds: "volume and notice", cursor: "the arrow and its shapes", fetch: "what a new terminal says",
                    light: "the paper version of it", widgets: "what sits on the empty desk", motion: "how much moves, the take too" })[strip.key]
            }

            // A dial over three quarters of a circle.
            Item {
                visible: strip.index < 6
                x: 129; y: 222
                Rectangle { x: -64; y: -64; width: 128; height: 128; radius: 64; color: "#0e0e0e"; border { width: 2; color: "#555555" } }
                Item {
                    visible: strip.at >= 0
                    rotation: -135 + 270 * strip.at / Math.max(1, root.count - 1)
                    Rectangle { x: -5; y: -64; width: 10; height: 44; color: "#e8e6df"; antialiasing: true }
                }
                Rectangle { visible: strip.at >= 0; x: -8; y: -8; width: 16; height: 16; radius: 8; color: "#e8e6df" }
                Repeater {
                    model: strip.index < 6 ? Switch.themes : []
                    Rectangle {
                        id: step
                        required property var modelData
                        required property int index
                        readonly property real a: (-135 + 270 * index / Math.max(1, root.count - 1)) * Math.PI / 180
                        readonly property bool on: index === strip.at
                        readonly property bool gives: Switch.gives(modelData, strip.key)
                        x: 100 * Math.sin(a) - 15; y: -100 * Math.cos(a) - 15
                        width: 30; height: 30; radius: 15
                        color: on ? "#c6ff00" : "transparent"
                        border { width: !on && modelData.id === root.t.id ? 2 : 0; color: gives ? "#e8e6df" : "#3a3a3a" }
                        Mono { anchors.centerIn: parent; text: step.index + 1; color: step.on ? "#0e0e0e" : step.gives ? "#8a8a8a" : "#444444"; font { pixelSize: 16; bold: step.on } }
                        TapHandler { enabled: step.gives; onTapped: { Switch.row = strip.index; Switch.tap(strip.key, step.modelData.id) } }
                    }
                }
            }
            Column {
                visible: strip.key === "light"
                x: 20; y: 110
                spacing: 10
                Repeater {
                    model: ["dark", "light", Weather.place ? "by the sun" : "by the clock"]
                    Rectangle {
                        required property string modelData
                        required property int index
                        readonly property bool on: index === Switch.light
                        width: 218; height: 62
                        color: on ? "#e8e6df" : "#0e0e0e"
                        border { width: 2; color: on ? "#e8e6df" : "#555555" }
                        Mono { x: 16; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData; color: parent.on ? "#0e0e0e" : "#8a8a8a"; font.bold: parent.on }
                        TapHandler { onTapped: { Switch.row = strip.index; Switch.setLight(parent.index) } }
                    }
                }
            }
            Grid {
                visible: strip.key === "widgets"
                x: 20; y: 110
                columns: 2
                spacing: 8
                Repeater {
                    model: strip.key === "widgets" ? strip.widgets : []
                    Rectangle {
                        required property string modelData
                        required property int index
                        readonly property bool on: !Switch.draft.hidden.includes(modelData)
                        readonly property bool aimed: strip.aimed && index === Switch.chip
                        // shortcut: ten widgets fit, with more the pads run into the readout.
                        width: 105; height: 58
                        color: on ? "#e8e6df" : "#0e0e0e"
                        border { width: aimed ? 4 : 2; color: aimed ? "#c6ff00" : on ? "#e8e6df" : "#555555" }
                        Mono { anchors.centerIn: parent; width: 93; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: parent.modelData; color: parent.on ? "#0e0e0e" : "#8a8a8a"; font { pixelSize: 14; bold: parent.on } }
                        TapHandler { onTapped: { Switch.row = strip.index; Switch.chip = parent.index; Switch.toggle(parent.modelData) } }
                    }
                }
            }
            Item {
                visible: strip.key === "motion"
                x: 20; y: 110
                Rectangle { x: 60; y: 14; width: 8; height: 222; color: "#0e0e0e"; border { width: 2; color: "#555555" } }
                Repeater {
                    model: Switch.motions
                    Item {
                        required property string modelData
                        required property int index
                        readonly property bool on: modelData === Switch.draft.motion
                        y: 230 - 105 * index - 20
                        width: 200; height: 40
                        Rectangle { x: 84; y: 19; width: 16; height: 2; color: "#555555" }
                        Rectangle { visible: parent.on; x: 36; y: 7; width: 56; height: 26; color: "#e8e6df" }
                        Mono { x: 112; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData; color: parent.on ? "#e8e6df" : "#8a8a8a" }
                        TapHandler { onTapped: { Switch.row = strip.index; Switch.change({ motion: parent.modelData }) } }
                    }
                }
            }

            // ---- the readout
            Dashes { x: 20; y: 464; width: 218 }
            Column {
                x: 20; y: 478
                width: 218
                spacing: 10
                Mono {
                    width: 218; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight
                    color: strip.foreign ? "#c6ff00" : "#e8e6df"
                    text: strip.index < 6 ? !strip.from ? "no theme has this part yet" : (strip.foreign ? "from " : "") + (strip.at + 1) + " " + [strip.from.name, strip.from.parts[strip.key][0], Switch.which(strip.from, strip.key).replace(/ /g, "\u00a0")].filter(w => w).join(" · ")
                        : strip.key === "light" ? ["dark", "light", Switch.draft.look][Switch.light] : strip.key === "widgets" ? `${strip.lit} of ${strip.widgets.length} lit` : Switch.draft.motion
                }
                Rectangle {
                    visible: !!strip.from && strip.key !== "sounds"
                    width: 218; height: strip.key === "icons" ? 50 : strip.key === "cursor" ? 64 : 123
                    color: Switch.colours(strip.from).bg ?? "#0e0e0e"
                    border { width: 1; color: "#2a2a2a" }
                    Item { anchors { fill: parent; margins: 6 } clip: true; Piece { anchors.fill: parent; modelData: strip.from; part: strip.key; small: strip.key === "icons" } }
                }
                Mono {
                    visible: strip.index > 5 || strip.key === "sounds" && !!strip.from
                    width: 218; wrapMode: Text.Wrap
                    color: "#e8e6df"; font { pixelSize: 34; bold: true }
                    text: strip.key === "sounds" ? strip.from?.parts.sounds[0] ?? "" : strip.key === "light" ? ["dark", "light", Switch.draft.look][Switch.light] : strip.key === "widgets" ? strip.lit + " on" : ({ none: "0 ms", less: "240 ms", full: "600 ms" })[Switch.draft.motion]
                }
                Mono {
                    visible: strip.index > 5
                    width: 218; wrapMode: Text.Wrap
                    font.pixelSize: 14; lineHeightMode: Text.FixedHeight; lineHeight: 21
                    text: strip.key === "light" ? Sun.text : strip.key === "widgets" ? strip.widgets.length ? "a dark key is a widget left off" : "this theme has none to switch off" : "less: 240 ms · none: every change is a cut"
                }
            }
        }
    }
}
