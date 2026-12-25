import QtQuick
import Quickshell
import qs.services
import "Words.js" as Words

// The to-do list to work with: write on the line to add, the box ticks, a click on the words changes them, the x takes one out.
// Text begins with the day and the time, if it has any.
Item {
    id: root
    required property var t
    required property var c
    property var editing: null           // the task whose words stand in a field
    property Item before: null           // who had the keys
    function back() { editing = null; before?.forceActiveFocus() }
    function due(task) { return !task.when ? "any day" : (Todo.late(task) ? "was due " : "") + Words.when(task, clock.date, Settings.time(task.when)) }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    component Field: TextInput {
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        maximumLength: 500
        color: root.c.fg
        selectionColor: root.c.fg; selectedTextColor: root.c.bg
        font { family: root.t.fonts.display; pixelSize: 22 }
        onActiveFocusChanged: if (!activeFocus) root.editing = null       // a click elsewhere
        Keys.onEscapePressed: root.back()
    }

    Head { t: root.t; c: root.c; text: "to do"; note: Todo.tasks.length ? Todo.tasks.length + " open" : "" }
    Field {
        id: entry
        readonly property var read: Todo.read(text)
        y: 50
        width: parent.width; height: 44
        rightPadding: text ? told.width + 12 : 0
        onActiveFocusChanged: if (activeFocus) root.before = root.before ?? root.parent
        onAccepted: if (Todo.add(text)) { clear(); list.positionViewAtBeginning() }
        Keys.onEscapePressed: { clear(); root.back() }
        Serif { t: root.t; visible: !entry.text; anchors.verticalCenter: parent.verticalCenter; width: parent.width; text: entry.activeFocus ? "fri 18:00 call home" : "write something down"; color: root.c.muted; font { pixelSize: 22; italic: true } }
        // What it understood of the day and the time.
        Mono {
            id: told
            t: root.t
            visible: entry.text
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            text: entry.read.day ? Settings.date(new Date(entry.read.day + "T12:00"), "ddd d MMM").toLowerCase() : "enter"
            color: root.c.acc
            font.pixelSize: 15
        }
    }
    Rectangle { y: 94; width: parent.width; height: 1; color: entry.activeFocus ? root.c.fg : root.c.muted }
    Serif { t: root.t; visible: !Todo.all.length; y: 116; width: parent.width; text: "Nothing left to do"; color: root.c.fg; font { pixelSize: 27; italic: true } }
    ListView {
        id: list
        y: 106
        width: parent.width; height: parent.height - y
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel { values: Todo.all }
        delegate: Item {
            id: task
            required property var modelData
            readonly property bool edited: root.editing === modelData
            readonly property color faint: modelData === Todo.next ? root.c.acc : root.c.muted
            width: list.width; height: what.height + (modelData.done ? 14 : 36)
            opacity: modelData.done ? 0.6 : 1
            HoverHandler { id: over }
            Rectangle {
                y: 6; width: 17; height: 17
                color: task.modelData.done ? root.c.muted : box.containsMouse ? root.c.line : "transparent"
                border { width: 1.5; color: task.faint === root.c.acc ? root.c.acc : root.c.fg }
                MouseArea { id: box; anchors { fill: parent; margins: -8 } hoverEnabled: true; onClicked: task.modelData.done ? Todo.untick(task.modelData) : Todo.tick(task.modelData) }
            }
            Serif {
                id: what
                t: root.t
                visible: !task.edited
                x: 30; y: 4; width: parent.width - x - 40
                wrapMode: Text.Wrap; maximumLineCount: 2
                text: task.modelData.what
                color: root.c.fg
                font { pixelSize: 22; strikeout: task.modelData.done; underline: words.containsMouse }
                MouseArea { id: words; anchors { fill: parent; margins: -4 } hoverEnabled: true; onClicked: { root.before = root.before ?? root.parent; root.editing = task.modelData } }
            }
            Mono { t: root.t; visible: !task.modelData.done; x: 30; y: what.height + 9; width: parent.width - x; text: task.edited ? "enter keeps it · esc" : root.due(task.modelData); color: task.faint; font.pixelSize: 15 }
            Loader {
                active: task.edited
                x: 30; width: parent.width - x; height: 32
                sourceComponent: Field {
                    text: task.modelData.text
                    Component.onCompleted: { forceActiveFocus(); cursorPosition = length }
                    onAccepted: if (Todo.change(task.modelData, text)) root.back()
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: root.c.fg }
                }
            }
            Rectangle {
                visible: !task.edited
                anchors.right: parent.right
                y: -2
                width: 38; height: 38
                color: gone.containsMouse ? root.c.fg : "transparent"
                Picto { anchors.centerIn: parent; width: 16; height: 16; path: "M4 4l14 14M18 4l-14 14"; color: gone.containsMouse ? root.c.bg : over.hovered ? root.c.fg : root.c.muted }
                MouseArea { id: gone; anchors.fill: parent; hoverEnabled: true; onClicked: Todo.remove(task.modelData) }
            }
        }
    }
}
