import QtQuick
import Quickshell
import qs.core
import qs.services

// The mix: one band for every part. The open one shows all the ways side by side, the others what is chosen.
Item {
    id: root
    readonly property var t: Switch.t
    readonly property int tall: 84      // of a closed row; an open one has 336

    Repeater {
        model: Switch.rows
        Item {
            id: row
            required property var modelData
            required property int index
            readonly property bool open: index === Switch.row
            readonly property bool part: index < 6
            readonly property var from: part ? Switch.giver(modelData.key) : null
            readonly property bool own: from?.id === root.t.id
            // An open row of tags needs no more room than a closed one.
            readonly property int extra: Switch.row < 6 ? 252 : 60
            y: 64 + root.tall * index + (index > Switch.row ? extra : 0)
            width: root.width; height: open ? root.tall + extra : root.tall
            clip: true

            TapHandler { onTapped: Switch.row = row.index }
            Rectangle { visible: !row.open; width: parent.width; height: 1; color: "#2a2a2a" }
            Rectangle { visible: row.open; x: 340; width: parent.width; height: 4; color: "#c6ff00" }
            Rectangle { visible: row.open; x: 340; anchors.bottom: parent.bottom; width: parent.width; height: 4; color: "#c6ff00" }

            Item {
                x: 40; y: row.open ? 24 : 14
                width: 280
                Mono { text: row.open ? `part ${row.index + 1} of ${Switch.rows.length}` : row.index + 1; font { pixelSize: 14; bold: true } }
                Serif { id: name; y: 20; width: 280; text: row.modelData.name; wrapMode: Text.Wrap; lineHeight: 0.9; font { italic: true; pixelSize: row.open ? 36 : 30 } }
                Serif {
                    visible: row.open && row.part
                    anchors { top: name.bottom; topMargin: 10 }
                    width: 280
                    wrapMode: Text.Wrap; textFormat: Text.StyledText
                    lineHeightMode: Text.FixedHeight; lineHeight: 26
                    text: (row.modelData.say ?? "") + (!row.from ? " No theme has any yet." : row.own ? "" : ` Taken from <font color="#c6ff00">${row.from.name}</font>: ${row.from.parts[row.modelData.key][0]}.`)
                }
            }

            // open: all the ways
            Loader {
                active: row.open && row.part
                x: 340
                sourceComponent: Item {
                    readonly property int first: Math.max(0, Math.min(Switch.themes.findIndex(t => t.id === row.from?.id) - 3, Switch.themes.length - 8))
                    Repeater {
                        model: Switch.themes
                        Way {
                            required property int index
                            visible: index >= parent.first && index < parent.first + 8
                            x: 278 * (index - parent.first)
                            part: row.modelData.key
                            on: modelData.id === row.from?.id
                            own: modelData.id === root.t.id
                        }
                    }
                }
            }
            // closed: what is chosen
            Way { visible: !row.open && row.part && !!row.from; x: 340; anchors.verticalCenter: parent.verticalCenter; small: true; modelData: row.from; part: row.modelData.key }
            Mono { visible: !row.open && row.part; x: 640; anchors.verticalCenter: parent.verticalCenter; text: row.from?.parts[row.modelData.key].join(": ") ?? "nobody has one yet; the system's stays" }
            Row {
                visible: !row.open && !!row.from
                anchors { right: parent.right; rightMargin: 40; verticalCenter: parent.verticalCenter }
                spacing: 5
                Repeater {
                    model: Switch.themes
                    Rectangle {
                        required property var modelData
                        width: 14; height: 14
                        anchors.verticalCenter: parent.verticalCenter
                        color: modelData.id === row.from?.id ? "#c6ff00" : "transparent"
                        border { width: 1; color: modelData.id === row.from?.id ? "#c6ff00" : modelData.id === root.t.id ? "#e8e6df" : "#555555" }
                    }
                }
                Mono { leftPadding: 14; font.pixelSize: 14; color: row.own ? "#8a8a8a" : "#c6ff00"; text: row.from ? (row.own ? `${Switch.number(row.from)} ${row.from.name} · its own` : `from ${Switch.number(row.from)} ${row.from.name}`) + (Switch.which(row.from, row.modelData.key) && ` · ${Switch.which(row.from, row.modelData.key)}`) : "" }
            }

            // the plain settings
            Loader {
                active: !row.part
                x: 340
                anchors.verticalCenter: parent.verticalCenter
                sourceComponent: Tags { at: row.index; times: ["none: a cut, 0 ms", "less: 240 ms", "full: the stare, 560 ms"] }
            }
        }
    }
    Rectangle { y: 64 + root.tall * 9 + (Switch.row < 6 ? 252 : 60); width: parent.width; height: 1; color: "#2a2a2a" }

    Column {
        x: 340; y: 1120
        width: 820
        Mono { text: "// keep this mix"; font.pixelSize: 14; bottomPadding: 10 }
        Dashes { width: 820 }
        Serif { topPadding: 8; textFormat: Text.PlainText; text: (Switch.naming ? Switch.name : "") + "_"; font { italic: true; pixelSize: 64 } color: Switch.naming ? "#e8e6df" : "#8a8a8a" }
        Row {
            topPadding: 6
            spacing: 6
            Mono { height: 24; verticalAlignment: Text.AlignVCenter; text: Switch.naming ? "type a name, then" : "a name for it:" }
            Cap { keys: [Switch.naming ? "enter" : "s"]; says: "it joins the themes as a band of its own"; onClicked: if (Switch.naming) Switch.keep(); else Switch.nameIt() }
        }
    }
    Column {
        x: 1260; y: 1120
        width: 1260
        Mono { text: "// mixes you kept"; font.pixelSize: 14; bottomPadding: 10 }
        Dashes { width: 1260 }
        Item { width: 1; height: 14 }
        Row {
            spacing: 14
            Repeater {
                model: Switch.draft.saved.slice(0, 4)
                Rectangle {
                    id: kept
                    required property var modelData
                    required property int index
                    width: 304; height: 46
                    color: "transparent"
                    border { width: 1; color: "#555555" }
                    Cap { id: slot; x: 14; anchors.verticalCenter: parent.verticalCenter; keys: ["f" + (kept.index + 1)] }
                    Mono { x: 70; width: 130; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; text: kept.modelData.name; color: "#e8e6df" }
                    Mono { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } width: 90; elide: Text.ElideRight; horizontalAlignment: Text.AlignRight; font.pixelSize: 14
                        text: Switch.made(kept.modelData) }
                    TapHandler { onTapped: Switch.wear(kept.modelData) }
                }
            }
            Mono { visible: !Switch.draft.saved.length; height: 46; verticalAlignment: Text.AlignVCenter; text: "none yet" }
        }
        Row {
            topPadding: 18
            spacing: 6
            Mono { height: 24; verticalAlignment: Text.AlignVCenter; text: root.t.name + " as it comes:" }
            Cap { keys: ["shift", "backspace"]; says: "every part goes back to its own, in one key"; onClicked: Switch.ownAgain() }
        }
    }
}
