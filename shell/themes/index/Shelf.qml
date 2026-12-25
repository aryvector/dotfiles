import QtQuick
import Quickshell
import qs.services
import "words.js" as Words

// Every window as a live miniature, by workspace. In the overview the chosen workspace is on the stage above and has a note here.
Item {
    id: root
    required property var s
    property int skip: -1            // the index of the workspace that is shown above
    property bool near: false        // its windows are the real ones
    property var slots: []
    property int sel: -1
    property bool capture: false
    property string hint
    property Item sheet: null        // with it the windows can be dragged over this sheet
    property var dragged: null       // the window in the hand, also one from the stage
    property point hand
    property int aim: -1             // the workspace that takes it when it is dropped now
    signal pulled(var w, point at)
    signal dropped
    signal lost
    signal picked(var w)
    signal entered(int index)
    signal moved(var w, var area, var event)
    readonly property int count: Windows.teams.reduce((sum, team) => sum + team.windows.length, 0)

    function ratio(w) { const [a = 16, b = 9] = w.lastIpcObject.size ?? []; return Math.max(0.6, Math.min(16 / 9, a / b)) }
    // All workspaces in one row: with many windows the miniatures get smaller.
    readonly property real tall: {
        const teams = Windows.teams;
        let fixed = 34 * (teams.length - 1) + (sheet ? 204 : 0), loose = 0;       // with room for a new one
        teams.forEach((team, i) => {
            if (i === skip) fixed += 330;
            else if (!team.windows.length) fixed += 170;
            else { fixed += 10 * (team.windows.length - 1); loose += team.windows.reduce((sum, w) => sum + ratio(w), 0) }
        });
        return Math.max(60, Math.min(169, loose ? (width - 48 - fixed) / loose : 169));
    }

    // Which workspace is at this x; as many as there are: the new one.
    function at(x) {
        for (let i = 0; i <= groups.count; i++) { const item = groups.itemAt(i) ?? fresh; if (Math.abs(x - 24 - item.x - item.width / 2) < item.width / 2 + 17) return i }
        return -1;
    }
    component Lit: Rectangle {
        anchors { fill: parent; leftMargin: -11; rightMargin: -11; topMargin: -9; bottomMargin: -25 }
        color: Qt.alpha(root.s.acc, 0.12)
        border { width: 2; color: root.s.acc }
        Mono { x: 11; anchors { bottom: parent.bottom; bottomMargin: 3 } s: root.s; color: root.s.accText; font { pixelSize: 16; bold: true } text: "let go: move here" }
    }
    component Edges: Item {
        Dash { width: parent.width; ink: root.s.muted }
        Dash { y: parent.height - 1; width: parent.width; ink: root.s.muted }
        Dash { width: parent.height; rotation: 90; transformOrigin: Item.TopLeft; x: 1; ink: root.s.muted }
        Dash { width: parent.height; rotation: 90; transformOrigin: Item.TopLeft; x: parent.width; ink: root.s.muted }
    }

    Section { x: 24; y: 18; width: parent.width - 48; s: root.s; lit: false; title: `every window · ${root.count} open` + (sheet ? " · hold super" : ""); count: root.hint }
    Row {
        x: 24; y: 66
        spacing: 34
        Repeater {
            id: groups
            model: Windows.teams.length      // a number: the pictures stay when a window comes or goes, and so does one in the hand
            Item {
                id: group
                required property int index
                readonly property var modelData: Windows.teams[index] ?? { id: 0, mark: "", name: "", windows: [] }
                readonly property bool here: index === root.skip
                readonly property var list: modelData.windows
                width: here ? 330 : Math.max(170, minis.width)
                height: 33 + root.tall
                z: list.includes(root.dragged) ? 1 : 0
                Lit { visible: root.aim === group.index }
                Mono { id: name; width: parent.width - 60; s: root.s; color: group.here || over.containsMouse ? root.s.accText : group.list.length ? root.s.fg : root.s.muted; text: Windows.called(group.modelData) }
                Mono { anchors.right: parent.right; s: root.s; color: root.s.muted; font.pixelSize: 16; text: group.index === Windows.current ? "here" : group.list.length ? String(group.list.length) : "empty" }
                MouseArea { id: over; width: parent.width; height: 30; hoverEnabled: true; onClicked: root.entered(group.index) }
                Edges {
                    visible: group.here || !group.list.length
                    y: 32
                    width: parent.width; height: root.tall
                    Mono {
                        x: 18; y: 16
                        width: parent.width - 36
                        s: root.s
                        color: root.s.muted
                        lineHeight: 1.2
                        maximumLineCount: 4
                        wrapMode: Text.Wrap
                        textFormat: Text.StyledText
                        readonly property string letters: root.slots.map((w, i) => group.list.includes(w) ? Words.LETTERS[i] : "").filter(l => l).join(" &nbsp; ")
                        text: !group.list.length ? "nothing open" : `${Words.number(group.list.length)} ${group.list.length === 1 ? "window" : "windows"}.<br>${root.near ? (group.list.length === 1 ? "its letter is on the window above:" : "their letters are on the windows above:") : "on the stage above:"}<br><font color="${root.s.accText}">${letters}</font>`
                    }
                }
                Row {
                    id: minis
                    visible: !group.here
                    y: 33
                    spacing: 10
                    Repeater {
                        model: ScriptModel { values: group.here ? [] : group.list }
                        Shot {
                            required property var modelData
                            readonly property int slot: root.slots.indexOf(modelData)
                            s: root.s
                            w: modelData
                            small: true
                            width: root.tall * root.ratio(modelData); height: root.tall
                            letter: Words.LETTERS[slot] ?? ""
                            on: slot >= 0 && slot === root.sel
                            capture: root.capture
                            sheet: root.sheet
                            carried: modelData === root.dragged
                            hand: root.hand
                            onPulled: at => root.pulled(modelData, at)
                            onDropped: root.dropped()
                            onLost: root.lost()
                            onPressed: root.picked(modelData)
                            onMoved: (area, event) => root.moved(modelData, area, event)
                        }
                    }
                }
            }
        }
        // Only while a window is dragged.
        Item {
            id: fresh
            visible: !!root.dragged
            width: 170; height: 33 + root.tall
            Lit { visible: root.aim === groups.count }
            Mono { s: root.s; text: Windows.fresh + " new" }
            Edges {
                y: 32
                width: parent.width; height: root.tall
                Mono { x: 18; y: 16; s: root.s; color: root.s.muted; text: "drop it here" }
            }
        }
    }
}
