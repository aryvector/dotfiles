import QtQuick
import Quickshell
import qs.services

// The to-do list: a line to write a new one, and all of them under it. A click on the box ticks, on the words changes them.
Item {
    id: root
    required property var t
    required property var c
    property var home: null              // gets the keys back
    property int changed: -1             // the line of the file that is being written anew

    component Field: TextInput {
        id: field
        property alias hint: ghost.text
        clip: true
        maximumLength: 300
        verticalAlignment: TextInput.AlignVCenter
        color: root.c.fg; selectionColor: root.c.acc; selectedTextColor: root.t.dark.onAcc
        font { family: root.t.fonts.mono; pixelSize: 16 }
        cursorDelegate: Rectangle { visible: field.activeFocus; width: 3; color: root.c.cursor }
        Mono { id: ghost; t: root.t; visible: !field.text; anchors.fill: parent; verticalAlignment: Text.AlignVCenter; color: root.c.muted }
    }
    function when(day, time) {           // "sat 26 dec 9:30" of what Todo.read found
        const date = new Date(day + "T" + (time || "12:00"));
        return [day ? date.toDateString() === new Date().toDateString() ? "today" : Settings.date(date, "ddd d MMM").toLowerCase() : "", time ? Settings.time(new Date("2000-01-01T" + time)) : ""].filter(part => part).join(" ");
    }

    Rectangle {
        width: parent.width; height: 42
        color: "transparent"
        border { width: 2; color: add.activeFocus ? root.c.fg : root.c.line }
        Mono { t: root.t; x: 14; anchors.verticalCenter: parent.verticalCenter; text: "+"; color: root.c.acc; font { pixelSize: 22; bold: true } }
        Field {
            id: add
            anchors { fill: parent; leftMargin: 40; rightMargin: read.width + 24 }
            hint: "tomorrow 9:30 dentist"
            onAccepted: if (Todo.add(text)) clear()
            Keys.onEscapePressed: { clear(); root.home?.forceActiveFocus() }
        }
        Mono { id: read; readonly property var found: add.text ? Todo.read(add.text) : null; t: root.t; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: found ? root.when(found.day, found.time) : ""; color: root.c.acc; font.pixelSize: 15 }
    }
    Mono { visible: !Todo.all.length; t: root.t; y: 58; text: "nothing to do."; color: root.c.muted }
    ListView {
        id: list
        y: 50
        width: parent.width; height: parent.height - y
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel { values: Todo.all; objectProp: "at" }
        delegate: Item {
            id: task
            required property var modelData
            readonly property bool open: root.changed === modelData.at
            width: list.width; height: 40
            HoverHandler { id: over }
            Rectangle { visible: over.hovered && !task.open; anchors.fill: parent; color: root.c.ghost }
            Rectangle {
                x: 2; anchors.verticalCenter: parent.verticalCenter
                width: 20; height: 20
                color: task.modelData.done ? root.c.muted : "transparent"
                border { width: 2; color: task.modelData.done ? root.c.muted : root.c.fg }
                Mono { visible: task.modelData.done; t: root.t; anchors.centerIn: parent; text: "×"; color: root.c.bg; font { pixelSize: 20; bold: true } }
                MouseArea { anchors { fill: parent; margins: -10 } onClicked: task.modelData.done ? Todo.untick(task.modelData) : Todo.tick(task.modelData) }
            }
            Serif {
                visible: !task.open
                t: root.t
                x: 38; anchors.verticalCenter: parent.verticalCenter
                width: due.x - x - 14
                text: task.modelData.what
                color: task.modelData.done ? root.c.muted : root.c.fg
                font { pixelSize: 19; strikeout: task.modelData.done }
                MouseArea { anchors { fill: parent; topMargin: -8; bottomMargin: -8 } onClicked: root.changed = task.modelData.at }
            }
            Mono {
                id: due
                visible: !task.open
                t: root.t
                anchors { right: parent.right; rightMargin: 38; verticalCenter: parent.verticalCenter }
                text: task.modelData.when ? root.when(Qt.formatDate(task.modelData.when, "yyyy-MM-dd"), task.modelData.time) : ""
                color: Todo.late(task.modelData) ? root.c.acc : root.c.muted
                font.pixelSize: 15
            }
            Loader {
                active: task.open
                x: 38; width: parent.width - 78; height: parent.height
                sourceComponent: Field {
                    text: task.modelData.text
                    Component.onCompleted: { forceActiveFocus(); selectAll() }
                    onAccepted: { const now = text; root.changed = -1; Todo.change(task.modelData, now); root.home?.forceActiveFocus() }
                    Keys.onEscapePressed: { root.changed = -1; root.home?.forceActiveFocus() }
                    onActiveFocusChanged: if (!activeFocus && root.changed === task.modelData.at) root.changed = -1
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 2; color: root.c.acc }
                }
            }
            Cross { visible: over.hovered || task.open; t: root.t; c: root.c; anchors { right: parent.right; rightMargin: 2; verticalCenter: parent.verticalCenter } onClicked: { root.changed = -1; Todo.remove(task.modelData) } }
        }
    }
}
