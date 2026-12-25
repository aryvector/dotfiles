import QtQuick
import Quickshell
import qs.core
import qs.services

// The to-do list to work with: a line to write a new one in, then every task. The box is done or not, a click on the words
// changes them, the x takes the task out. The next one has a full box.
Item {
    id: root
    required property var t
    required property var c
    required property Item home          // gets the keys back
    property real rows: 8                 // that many at once, the wheel shows the others
    property int changing: -1
    readonly property int cast: Look.light ? 0 : 3
    height: 46 + 40 * rows

    function when(task) { return (Settings.date(task.when, "ddd d MMM").toLowerCase() + (task.time ? " " + Settings.time(task.when) : "")) }

    component Field: TextInput {
        id: field
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        maximumLength: 300
        color: root.c.ink
        selectionColor: root.c.ink
        selectedTextColor: root.c.void
        cursorDelegate: Rectangle { visible: field.activeFocus; width: 12; color: root.c.ink }
        font { family: root.t.fonts.display; pixelSize: 32 }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: parent.activeFocus ? 4 : 2; color: parent.activeFocus ? root.c.ink : root.c.dim }
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    Field {
        id: entry
        width: root.width; height: 38
        leftPadding: 36; rightPadding: due.width + 8
        onAccepted: if (Todo.add(text)) clear()
        Keys.onEscapePressed: { clear(); root.home.forceActiveFocus() }
        Dot { t: root.t; x: 4; anchors.verticalCenter: parent.verticalCenter; text: "+"; color: root.c.ink; font.pixelSize: 32 }
        Dot { visible: !entry.text; t: root.t; x: 36; anchors.verticalCenter: parent.verticalCenter; text: "a new one, like: tomorrow 9:30 dentist"; color: root.c.dim }
        // What the words become, while they are typed.
        Dot {
            id: due
            readonly property var read: Todo.read(entry.text)
            t: root.t
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            text: !entry.text || !read.day && !read.time ? "" : root.when({ when: new Date((read.day || Qt.formatDate(clock.date, "yyyy-MM-dd")) + "T" + (read.time || "12:00")), time: read.time })
            color: root.c.dim
        }
    }
    ListView {
        id: list
        y: 46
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
            Rectangle { x: 2; y: 9; width: 22; height: 22; color: row.next ? root.c.ink : "transparent"; border { width: 3; color: row.task.done ? root.c.dim : root.c.ink } }
            Dot { visible: row.task.done; t: root.t; x: 2; width: 24; height: 38; horizontalAlignment: Text.AlignHCenter; text: "×"; color: root.c.dim; font.pixelSize: 32 }
            Dot {
                id: words
                visible: !row.changes
                t: root.t
                x: 36; height: 40
                width: Math.min(implicitWidth, root.width - x - 40 - due.width)
                text: row.task.what
                color: row.task.done ? root.c.dim : root.c.ink
                cast: root.cast
                font { pixelSize: 32; strikeout: row.task.done; underline: change.containsMouse }
            }
            MouseArea { width: 34; height: 40; onClicked: if (row.task.done) Todo.untick(row.task); else Todo.tick(row.task) }
            MouseArea { id: change; visible: !row.changes; x: 34; width: words.width + 2; height: 40; hoverEnabled: true; onClicked: root.changing = row.index }
            Dot {
                id: due
                visible: !row.changes
                t: root.t
                anchors { right: parent.right; rightMargin: 30 }
                height: 40
                text: row.task.done || !row.task.when ? "" : Todo.late(row.task) ? "late" : root.when(row.task)
                color: Todo.late(row.task) ? root.c.ink : root.c.dim
                cast: root.cast
            }
            Dot {
                visible: over.hovered
                t: root.t
                anchors { right: parent.right; rightMargin: 4 }
                height: 40
                text: "×"
                color: gone.containsMouse ? root.c.ink : root.c.dim
                font.pixelSize: 40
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
    Dot { visible: !Todo.all.length; t: root.t; y: 52; height: 40; text: "nothing to do"; color: root.c.dim; cast: root.cast; font.pixelSize: 32 }
}
