import QtQuick
import Quickshell
import qs.services
import "Words.js" as Words

// The paper with the list, to work with: write on the line to add, the box ticks, a click on the words changes them, the x takes
// one out. Text begins with the day and the time, if it has any.
Item {
    id: note
    required property var t
    required property var c
    property var editing: null           // the task whose words stand in a field
    property Item before: null           // who had the keys
    readonly property color faint: "#5c594f"
    function back() { editing = null; before?.forceActiveFocus() }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    width: 410; height: 384
    rotation: -2
    Rectangle { x: 9; y: 9; width: parent.width; height: parent.height; radius: 6; color: note.c.shade; antialiasing: true }
    Rectangle { anchors.fill: parent; radius: 6; color: note.c.paper; border { width: 3; color: note.c.ink } antialiasing: true }
    MouseArea { anchors.fill: parent; onClicked: note.back() }      // a click on the paper is not a click on the mat

    component Written: Mono { t: note.t; y: 34; color: note.c.ink; font { pixelSize: 14; bold: true; letterSpacing: 1.1 } }
    Written { x: 29; text: "// to-do" }
    Written { anchors { right: parent.right; rightMargin: 29 } text: Todo.all.length ? Todo.done.length ? `${Todo.done.length} of ${Todo.all.length}` : Todo.tasks.length + " open" : "" }

    component Field: TextInput {
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        maximumLength: 500
        color: note.c.ink
        selectionColor: note.t.dark.acc; selectedTextColor: note.c.ink
        font { family: note.t.fonts.display; pixelSize: 20 }
        cursorDelegate: Rectangle { width: 3; radius: 1.5; color: note.t.dark.pink; visible: parent.activeFocus }
        onActiveFocusChanged: if (!activeFocus) note.editing = null       // a click elsewhere
        Keys.onEscapePressed: note.back()
    }
    Field {
        id: entry
        readonly property var read: Todo.read(text)
        x: 63; y: 60
        width: 318; height: 42
        rightPadding: text ? told.width + 12 : 0
        onActiveFocusChanged: if (activeFocus) note.before = note.before ?? note.parent
        onAccepted: if (Todo.add(text)) { clear(); list.positionViewAtBeginning() }
        Keys.onEscapePressed: { clear(); note.back() }
        Serif { t: note.t; visible: !entry.text; anchors.verticalCenter: parent.verticalCenter; text: entry.activeFocus ? "fri 18:00 call home" : "something new"; color: note.faint; font.italic: true }
        // What it understood of the day and the time.
        Rectangle {
            id: told
            visible: entry.text
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            width: day.implicitWidth + 20; height: 26; radius: 10
            color: note.t.dark.acc
            border { width: 2; color: note.c.ink }
            Mono { id: day; t: note.t; anchors.centerIn: parent; text: entry.read.day ? Settings.date(new Date(entry.read.day + "T12:00"), "ddd d MMM").toLowerCase() : "enter"; color: note.c.ink; font { pixelSize: 14; bold: true } }
        }
    }
    Rectangle {
        x: 29; y: 70
        width: 22; height: 22; radius: 11
        color: note.t.dark.acc
        border { width: 3; color: note.c.ink }
        Mono { t: note.t; anchors.centerIn: parent; text: "+"; color: note.c.ink; font { pixelSize: 15; bold: true } }
        MouseArea { anchors { fill: parent; margins: -8 } onClicked: entry.forceActiveFocus() }
    }
    Rectangle { x: 29; y: 102; width: 352; height: 3; radius: 1.5; color: note.c.ink }
    Serif { t: note.t; visible: !Todo.all.length; x: 29; y: 126; text: "nothing left to do."; color: note.c.ink; font.pixelSize: 26 }

    ListView {
        id: list
        x: 29; y: 108
        width: 352; height: note.height - y - 14
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel { values: Todo.all }
        delegate: Item {
            id: task
            required property var modelData
            required property int index
            readonly property bool edited: note.editing === modelData
            readonly property string due: modelData.done ? "" : Words.due(modelData, clock.date, Settings.date)
            width: 352; height: 46
            HoverHandler { id: over }
            Rectangle {
                y: 12; width: 22; height: 22; radius: 6
                color: task.modelData.done ? note.t.dark.acc : box.containsMouse ? note.t.dark.blue : "transparent"
                border { width: 3; color: note.c.ink }
                MouseArea { id: box; anchors { fill: parent; margins: -8 } hoverEnabled: true; onClicked: task.modelData.done ? Todo.untick(task.modelData) : Todo.tick(task.modelData) }
            }
            Serif {
                t: note.t
                visible: !task.edited
                x: 34; anchors.verticalCenter: parent.verticalCenter
                width: parent.width - x - 38 - (chip.visible ? chip.width + 6 : 0)
                text: task.modelData.what
                color: task.modelData.done ? "#665f4a" : note.c.ink
                font { strikeout: task.modelData.done; underline: words.containsMouse }
                MouseArea { id: words; anchors { fill: parent; margins: -8 } hoverEnabled: true; onClicked: { note.before = note.before ?? note.parent; note.editing = task.modelData } }
            }
            Loader {
                active: task.edited
                x: 34; width: parent.width - x; height: 44
                sourceComponent: Field {
                    text: task.modelData.text
                    Component.onCompleted: { forceActiveFocus(); cursorPosition = length }
                    onAccepted: if (Todo.change(task.modelData, text)) note.back()
                    Rectangle { anchors { bottom: parent.bottom; bottomMargin: 5 } width: parent.width; height: 3; radius: 1.5; color: note.t.dark.pink }
                }
            }
            Rectangle {
                id: chip
                visible: task.due && !task.edited
                anchors { right: parent.right; rightMargin: 38; verticalCenter: parent.verticalCenter }
                width: when.implicitWidth + 20; height: 26; radius: 10
                color: ["today", "late"].includes(task.due.split(" ")[0]) ? note.t.dark.pink : note.t.dark.cream
                border { width: 2; color: note.c.ink }
                // Of today the time says more than the word.
                Mono { id: when; t: note.t; anchors.centerIn: parent; text: task.due === "today" && task.modelData.time ? Settings.time(task.modelData.when) : task.due; color: note.c.ink; font { pixelSize: 15; bold: true } }
            }
            Rectangle {
                visible: !task.edited
                anchors { right: parent.right; rightMargin: -5; verticalCenter: parent.verticalCenter }
                width: 34; height: 34; radius: 17
                color: gone.containsMouse ? note.t.dark.pink : "transparent"
                border { width: gone.containsMouse ? 3 : 0; color: note.c.ink }
                Picto { anchors.centerIn: parent; width: 14; height: 14; path: "M4 4l14 14M18 4l-14 14"; color: over.hovered ? note.c.ink : note.faint }
                MouseArea { id: gone; anchors.fill: parent; hoverEnabled: true; onClicked: Todo.remove(task.modelData) }
            }
            Dashes { visible: task.index < list.count - 1; y: 44; width: parent.width; color: "#c9c1a8" }
        }
    }
    Tape { x: 133; y: -15; width: 150; rotation: 3; color: note.c.acc; stripe: "#a8d900" }
}
