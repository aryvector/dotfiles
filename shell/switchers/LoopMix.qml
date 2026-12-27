import QtQuick
import QtQuick.Shapes
import Quickshell
import qs.core
import qs.services

// The mix as a table of transfers: a row for each part, a column for each station. The thin line is the theme as it comes,
// the thick one the way that was chosen.
Item {
    id: root
    readonly property var t: Switch.t
    readonly property int count: Switch.themes.length
    readonly property int own: Switch.themes.findIndex(t => t.id === root.t.id)
    readonly property real pitch: Math.min(188, 1512 / count)
    readonly property int wide: Math.min(160, pitch - 20)
    readonly property int high: Math.round(wide * 9 / 16)
    readonly property int tall: 122          // a row of the table; a row of chips has 113
    readonly property var route: Switch.rows.slice(0, 6).map(row => { const from = Switch.giver(row.key); return from ? Switch.themes.findIndex(t => t.id === from.id) : -1 })
    function middle(i) { return 424 + pitch * (i + 0.5) }
    function above(row) { return 214 + tall * row }
    function begins(row) { return above(row) + (tall - high) / 2 }

    // ---- the stations
    Repeater {
        model: Switch.themes
        Column {
            required property var modelData
            required property int index
            readonly property color ink: modelData.status === "coming" ? "#8a8a8a" : "#e8e6df"
            x: root.middle(index) - width / 2; y: 128
            width: root.pitch - 6
            spacing: 8
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 34; height: 30
                color: parent.index === root.own ? "#c6ff00" : "transparent"
                border { width: 2; color: parent.index === root.own ? "#c6ff00" : parent.ink }
                Mono { anchors.centerIn: parent; text: Switch.number(parent.parent.modelData); color: parent.parent.index === root.own ? "#0e0e0e" : parent.parent.ink; font.bold: true }
            }
            Sign { width: parent.width; height: 26; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: parent.modelData.name; color: parent.ink; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11 }
        }
    }

    // ---- the way, behind the cells, so that it shows only between the rows
    Repeater { model: 10; Dashes { required property int index; x: 80; y: index < 7 ? root.above(index) : 946 + 113 * (index - 6); width: 1860 } }
    Repeater { model: 61; Rectangle { required property int index; x: root.middle(root.own) - 1; y: 214 + 12 * index; width: 2; height: 4; color: "#c6ff00" } }
    Shape {
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "#c6ff00"; strokeWidth: 10; fillColor: "transparent"; joinStyle: ShapePath.RoundJoin
            PathPolyline {
                path: {
                    const at = i => root.middle(root.route[i] < 0 ? root.own : root.route[i]), points = [Qt.point(root.middle(root.own), 214)];
                    // Straight out of a cell and into the next, so that the line is not cut by the cells beside it.
                    for (let i = 0; i < 6; i++) points.push(Qt.point(at(i), root.begins(i) - 12), Qt.point(at(i), root.begins(i) + root.high + 12));
                    points.push(Qt.point(root.middle(root.own), 946));
                    return points;
                }
            }
        }
    }

    Repeater {
        model: Switch.rows
        Item {
            id: row
            required property var modelData
            required property int index
            readonly property bool on: index === Switch.row
            readonly property bool part: index < 6
            y: part ? root.above(index) : 946 + 113 * (index - 6)
            width: 1960; height: part ? root.tall : 113

            TapHandler { onTapped: Switch.row = row.index }
            Rectangle { visible: row.on; x: 60; y: 1; width: 6; height: parent.height - 1; color: "#c6ff00" }
            Sign { x: 80; y: row.part ? 30 : 34; text: row.modelData.name; color: row.on ? "#c6ff00" : "#e8e6df"; font.pixelSize: 22 }
            Mono {
                x: 80; y: row.part ? 66 : 70
                width: 330; elide: Text.ElideRight
                font.pixelSize: 14
                text: ({ window: "how you move between windows", icons: "bar, switcher and launcher", clock: "the big one on the desk", sounds: "volume and notice", cursor: "the arrow and its shapes", fetch: "what a new terminal says",
                    light: "the paper version of the theme", widgets: "what sits on the empty desk", motion: "also slows or stops the train" })[row.modelData.key]
            }
            Repeater {
                model: row.part ? Switch.themes : []
                Rectangle {
                    id: cell
                    required property var modelData
                    required property int index
                    readonly property bool has: Switch.gives(modelData, row.modelData.key)
                    readonly property bool on: index === root.route[row.index]
                    // The line comes in from the right: the word goes to the other side.
                    readonly property bool fromRight: on && index < (row.index && root.route[row.index - 1] >= 0 ? root.route[row.index - 1] : root.own)
                    x: root.middle(index) - root.wide / 2; y: (root.tall - root.high) / 2
                    width: root.wide; height: root.high
                    color: has ? Switch.colours(modelData).bg : "#151515"
                    border { width: 1; color: "#2a2a2a" }
                    Item {
                        anchors { fill: parent; margins: 6 }
                        clip: true
                        Piece { anchors.fill: parent; modelData: Switch.shown(cell.modelData, row.modelData.key); part: row.modelData.key; small: row.modelData.key === "icons" }
                    }
                    Mono { visible: !cell.has; anchors.centerIn: parent; text: "–"; color: "#555555" }
                    Mono { visible: cell.has && row.modelData.key === "sounds"; anchors.centerIn: parent; width: Math.min(implicitWidth, parent.width - 8); elide: Text.ElideRight; text: cell.modelData.parts?.sounds?.[0] ?? ""; color: cell.on ? "#e8e6df" : "#8a8a8a" }
                    Mono { anchors { left: parent.right; leftMargin: -parent.width / 2 + 12; top: parent.bottom; topMargin: 8 } text: cell.on ? Switch.which(Switch.giver(row.modelData.key), row.modelData.key) : ""; color: "#c6ff00"; font.pixelSize: 14 }
                    Rectangle { visible: cell.on; anchors { fill: parent; margins: -4 } color: "transparent"; border { width: 4; color: "#c6ff00" } }
                    Rectangle { visible: cell.on && cell.index !== root.own; anchors.horizontalCenter: parent.horizontalCenter; y: -17; width: 31; height: 31; radius: 16; color: "#0e0e0e"; border { width: 5; color: "#e8e6df" } }
                    Mono { visible: cell.on && cell.index !== root.own; x: cell.fromRight ? parent.width / 2 - 24 - width : parent.width / 2 + 24; y: -25; text: "transfer"; color: "#c6ff00"; font.pixelSize: 14 }
                    TapHandler { enabled: cell.has; onTapped: { Switch.row = row.index; Switch.tap(row.modelData.key, cell.modelData.id) } }
                }
            }
            Tags { visible: !row.part; x: 432; anchors.verticalCenter: parent.verticalCenter; at: row.index; times: ["none: a cut, 0 ms", "less: 300 ms", "full: the train passes, 900 ms"] }
        }
    }

    // ---- the ticket
    Rectangle {
        x: 2000; y: 128
        width: 480; height: lines.height + 44
        color: "#e8e6df"
        component Line: Mono { x: 26; width: 428; elide: Text.ElideRight; color: "#0e0e0e"; textFormat: Text.StyledText; lineHeightMode: Text.FixedHeight; lineHeight: 26 }
        component Tear: Item { width: 480; height: 30; Row { y: 14; spacing: 4; Repeater { model: 48; Rectangle { width: 6; height: 2; color: "#0e0e0e" } } } }
        Column {
            id: lines
            y: 22
            width: parent.width
            Line { color: "#555555"; text: Quickshell.env("USER") + " loop line · ticket きっぷ" }
            Sign { x: 26; width: 428; elide: Text.ElideLeft; text: (Switch.naming ? Switch.name : "") + "_"; color: "#0e0e0e"; font { pixelSize: 34; weight: Font.Black } }
            Line { color: "#555555"; text: Switch.naming ? "type a name, then <b>enter</b> to keep it" : "press <b>s</b> to give it a name and keep it" }
            Tear {}
            Line { text: `from &nbsp;<b>${Switch.number(root.t)} ${root.t.name}</b>` }
            Repeater {
                model: Switch.rows.slice(0, 6).filter((row, i) => root.route[i] >= 0 && root.route[i] !== root.own)
                Row {
                    id: change
                    required property var modelData
                    readonly property var from: Switch.giver(modelData.key)
                    x: 26
                    spacing: 8
                    Mono { height: 26; text: change.modelData.name; color: "#0e0e0e" }
                    Rectangle { width: station.width + 8; height: 20; color: "#c6ff00"; Mono { id: station; x: 4; text: change.from ? Switch.number(change.from) + " " + change.from.name : ""; color: "#0e0e0e" } }
                    Mono { text: change.from?.parts[change.modelData.key][0] ?? ""; color: "#0e0e0e" }
                }
            }
            Line {
                color: "#555555"
                readonly property var rest: Switch.rows.slice(0, 6).filter((row, i) => root.route[i] === root.own).map(row => row.name)
                visible: rest.length > 0
                text: rest.join(", ") + ": its own"
                wrapMode: Text.Wrap
            }
            Line {
                color: "#555555"
                readonly property int lit: (root.t.widgets ?? []).filter(w => !Switch.draft.hidden.includes(w)).length
                text: `${["dark", "light", "by the sun"][Switch.light]} · ${lit} widget${lit === 1 ? "" : "s"} · ${Switch.draft.motion === "none" ? "no" : Switch.draft.motion} motion`
            }
            Tear {}
            Line { color: "#555555"; text: "valid until you change it · no. " + String(Switch.draft.saved.length + 1).padStart(4, "0") }
        }
    }
    Column {
        x: 2000; y: 640
        width: 480
        Mono { text: "// tickets you kept"; font.pixelSize: 14; bottomPadding: 10 }
        Dashes { width: 480 }
        Item { width: 1; height: 14 }
        Repeater {
            model: Switch.draft.saved.slice(0, 4)
            Item {
                id: kept
                required property var modelData
                required property int index
                width: 480; height: 56
                Rectangle {
                    width: 480; height: 46
                    color: "transparent"
                    border { width: 1; color: "#555555" }
                    Cap { x: 14; anchors.verticalCenter: parent.verticalCenter; keys: ["f" + (kept.index + 1)] }
                    Mono { x: 70; width: 170; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; text: kept.modelData.name; color: "#e8e6df" }
                    Mono { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } width: 220; elide: Text.ElideRight; horizontalAlignment: Text.AlignRight; font.pixelSize: 14; text: Switch.made(kept.modelData) }
                    TapHandler { onTapped: Switch.wear(kept.modelData) }
                }
            }
        }
        Mono { width: 480; wrapMode: Text.Wrap; topPadding: 8; lineHeightMode: Text.FixedHeight; lineHeight: 24; text: Switch.draft.saved.length ? "A kept ticket also shows on the ring, as a small stub at its station." : "none yet. A kept ticket also shows on the ring, as a small stub at its station." }
    }
}
