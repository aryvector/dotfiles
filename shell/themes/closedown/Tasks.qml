import QtQuick
import Quickshell
import qs.services

// The to-do list to work with: a line to write a new one in, then every task. The box is done or not, a click on the words
// changes them, the x takes the task out. The box of the next one is lit.
Item {
    id: root
    required property var t
    required property var c
    required property Item home          // gets the keys back
    property int rows: 8                 // that many at once, the wheel shows the others
    property int changing: -1
    height: 44 + 40 * rows

    function when(task) { return (Settings.date(task.when, "ddd d MMM").toLowerCase() + (task.time ? " " + Settings.time(task.when) : "")) }

    component Field: TextInput {
        id: field
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        maximumLength: 300
        color: root.c.fg
        selectionColor: root.c.slab
        selectedTextColor: root.c.onSlab
        cursorDelegate: Rectangle { visible: field.activeFocus; width: 9; color: root.c.accText }
        font { family: root.t.fonts.mono; pixelSize: 19; bold: true }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 3; color: parent.activeFocus ? root.c.accText : root.c.edge }
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    Field {
        id: entry
        width: root.width; height: 38
        leftPadding: 36; rightPadding: due.width + 8
        onAccepted: if (Todo.add(text)) clear()
        Keys.onEscapePressed: { clear(); root.home.forceActiveFocus() }
        Mono { t: root.t; x: 4; anchors.verticalCenter: parent.verticalCenter; text: "+"; color: root.c.accText; font { pixelSize: 26; bold: true } }
        Mono { visible: !entry.text; t: root.t; x: 36; anchors.verticalCenter: parent.verticalCenter; text: "a new one, like: tomorrow 9:30 dentist"; color: root.c.muted; font.pixelSize: 17 }
        // What the words become, while they are typed.
        Mono {
            id: due
            readonly property var read: Todo.read(entry.text)
            t: root.t
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            text: !entry.text || !read.day && !read.time ? "" : root.when({ when: new Date((read.day || Qt.formatDate(clock.date, "yyyy-MM-dd")) + "T" + (read.time || "12:00")), time: read.time })
            color: root.c.accText
            font.pixelSize: 17
        }
    }
    ListView {
        id: list
        y: 44
        width: root.width; height: 40 * root.rows
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: Todo.all.length      // a number: the list stays where it is while a task changes
        delegate: Item {
            id: row
            required property int index
            readonly property var task: Todo.all[index] ?? ({ what: "", text: "", done: false })
            readonly property bool changes: root.changing === index
            readonly property bool next: !!Todo.next && task.raw === Todo.next.raw
            width: root.width; height: 40
            HoverHandler { id: over }
            Rectangle { x: 2; y: 10; width: 20; height: 20; color: row.task.done ? root.c.edge : row.next ? root.c.acc : "transparent"; border { width: 3; color: row.task.done ? root.c.dim : root.c.fg } }
            Mono {
                id: words
                visible: !row.changes
                t: root.t
                x: 36; height: 40
                width: Math.min(implicitWidth, root.width - x - 40 - due.width)
                text: row.task.what
                color: row.task.done ? root.c.muted : root.c.fg
                font { pixelSize: 19; bold: !row.task.done; strikeout: row.task.done; underline: change.containsMouse }
            }
            MouseArea { width: 34; height: 40; onClicked: if (row.task.done) Todo.untick(row.task); else Todo.tick(row.task) }
            MouseArea { id: change; visible: !row.changes; x: 34; width: words.width + 2; height: 40; hoverEnabled: true; onClicked: root.changing = row.index }
            Mono {
                id: due
                visible: !row.changes
                t: root.t
                anchors { right: parent.right; rightMargin: 30 }
                height: 40
                text: row.task.done || !row.task.when ? "" : Todo.late(row.task) ? "late" : root.when(row.task)
                color: Todo.late(row.task) ? root.c.warn : root.c.muted
                font { pixelSize: 17; bold: Todo.late(row.task) }
            }
            Mono {
                visible: over.hovered
                t: root.t
                anchors { right: parent.right; rightMargin: 4 }
                height: 40
                text: "×"
                color: gone.containsMouse ? root.c.accText : root.c.fg
                font { pixelSize: 26; bold: true }
                MouseArea { id: gone; anchors { fill: parent; leftMargin: -8; rightMargin: -4 } hoverEnabled: true; onClicked: { root.changing = -1; Todo.remove(row.task) } }
            }
            Loader {
                active: row.changes
                x: 34; width: root.width - 74; height: 38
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
    Mono { visible: !Todo.all.length; t: root.t; y: 56; text: "nothing to do"; color: root.c.muted; font.pixelSize: 19 }
}
