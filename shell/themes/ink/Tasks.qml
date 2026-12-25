import QtQuick
import Quickshell
import qs.services
import "words.js" as Words

// The to-do list to work with: a line to write a new one in, then every task. The box is done or not, a click on the words
// changes them, the x takes the task out.
Item {
    id: root
    required property var k
    required property Item home          // gets the keys back
    property int rows: 6                 // that many at once, the wheel shows the others
    property int changing: -1
    height: 40 + 37 * rows

    SystemClock { id: clock; precision: SystemClock.Minutes }
    component Field: TextInput {
        id: field
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        maximumLength: 300
        color: root.k.c.fg
        selectionColor: root.k.c.fg
        selectedTextColor: root.k.c.bg
        cursorDelegate: Rectangle { visible: field.activeFocus; width: 3; color: root.k.c.deep }
        font { family: root.k.fonts.mono; pixelSize: 16 }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 2; color: parent.activeFocus ? root.k.c.deep : root.k.c.line }
    }

    Field {
        id: entry
        width: root.width; height: 34
        leftPadding: 28; rightPadding: due.width + 8
        onAccepted: if (Todo.add(text)) clear()
        Keys.onEscapePressed: { clear(); root.home.forceActiveFocus() }
        Mono { k: root.k; anchors.verticalCenter: parent.verticalCenter; text: "+"; font { pixelSize: 20; bold: true } }
        Mono { visible: !entry.text; k: root.k; x: 28; anchors.verticalCenter: parent.verticalCenter; text: "a new one, like: tomorrow 9:30 dentist"; color: root.k.c.muted }
        // What the words become, while they are typed.
        Mono {
            id: due
            readonly property var read: Todo.read(entry.text)
            readonly property date at: new Date((read.day || Qt.formatDate(clock.date, "yyyy-MM-dd")) + "T" + (read.time || "12:00"))
            k: root.k
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            text: !entry.text ? "" : (read.day ? Settings.date(at, "ddd d MMM").toLowerCase() + " " : "") + (read.time ? Settings.time(at) : "")
            color: root.k.c.accText
        }
    }
    ListView {
        id: list
        y: 40
        width: root.width; height: 37 * root.rows
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: Todo.all.length      // a number: the list stays where it is while a task changes
        delegate: Item {
            id: row
            required property int index
            readonly property var task: Todo.all[index] ?? ({ what: "", text: "", done: false })
            readonly property bool changes: root.changing === index
            readonly property string when: task.done || !task.when ? "" : Words.until(task, clock.date, Settings)
            readonly property bool waits: !!when && (when === "late" || !!Todo.next && task.raw === Todo.next.raw)
            width: root.width; height: 37
            HoverHandler { id: over }
            Rectangle { y: 11; width: 15; height: 15; color: row.task.done ? root.k.c.fg : "transparent"; border { width: 2; color: root.k.c.fg } }
            Mono {
                id: words
                visible: !row.changes
                k: root.k
                x: 28; anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, root.width - x - 40 - (row.waits ? tag.width : later.width))
                text: row.task.what
                color: row.task.done ? root.k.c.muted : root.k.c.fg
                font { pixelSize: 16; strikeout: row.task.done; underline: change.containsMouse }
            }
            MouseArea { width: 28; height: 37; onClicked: if (row.task.done) Todo.untick(row.task); else Todo.tick(row.task) }
            MouseArea { id: change; visible: !row.changes; x: 28; width: words.width; height: 37; hoverEnabled: true; onClicked: root.changing = row.index }
            Wait { id: tag; visible: row.waits && !row.changes; k: root.k; anchors { right: parent.right; rightMargin: 30; verticalCenter: parent.verticalCenter } text: row.when }
            Mono { id: later; visible: !row.waits && !row.changes; k: root.k; anchors { right: parent.right; rightMargin: 30; verticalCenter: parent.verticalCenter } text: row.when; color: root.k.c.muted }
            Mono {
                visible: over.hovered
                k: root.k
                anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                text: "×"
                font { pixelSize: 22; bold: true }
                color: gone.containsMouse ? root.k.c.deep : root.k.c.fg
                MouseArea { id: gone; anchors { fill: parent; margins: -8 } hoverEnabled: true; onClicked: { root.changing = -1; Todo.remove(row.task) } }
            }
            Loader {
                active: row.changes
                x: 28; width: root.width - 66; height: 35
                sourceComponent: Field {
                    text: row.task.text
                    Component.onCompleted: { forceActiveFocus(); selectAll() }
                    onAccepted: if (Todo.change(row.task, text)) root.home.forceActiveFocus()
                    onActiveFocusChanged: if (!activeFocus) root.changing = -1
                    Keys.onEscapePressed: root.home.forceActiveFocus()
                }
            }
        }
    }
    Mono { visible: !Todo.all.length; k: root.k; y: 52; text: "nothing is left to do"; color: root.k.c.muted }
}
