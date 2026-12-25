import QtQuick
import Quickshell
import qs.services
import "due.js" as Due

// The orders, to work with: write on the line to add one, the box ticks, a click on the words changes them, the x takes one
// out. The words begin with the day and the time, if it has any.
Item {
    id: root
    required property var k
    property var editing: null           // the order whose words stand in a field
    property Item before: null           // who had the keys
    readonly property var c: k.c
    function back() { editing = null; before?.forceActiveFocus() }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    component Field: TextInput {
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        maximumLength: 500
        color: root.c.fg
        selectionColor: root.c.acc; selectedTextColor: root.c.onAcc
        font { family: root.k.fonts.mono; pixelSize: 16 }
        cursorDelegate: Rectangle { width: 9; color: root.c.acc; opacity: 0.7; visible: parent.activeFocus }
        onActiveFocusChanged: if (!activeFocus) root.editing = null       // a click elsewhere
        Keys.onEscapePressed: root.back()
    }
    Rectangle { visible: entry.activeFocus; width: parent.width; height: 41; color: root.c.card; border { width: 1; color: root.c.acc } }
    Mono { k: root.k; x: 14; height: 41; verticalAlignment: Text.AlignVCenter; text: "[+]"; color: root.c.accText; font.pixelSize: 16; MouseArea { anchors { fill: parent; margins: -10 } onClicked: entry.forceActiveFocus() } }
    Field {
        id: entry
        readonly property var read: Todo.read(text)
        x: 56; width: parent.width - x - 14; height: 41
        rightPadding: text ? told.width + 12 : 0
        onActiveFocusChanged: if (activeFocus) root.before = root.before ?? root.parent
        onAccepted: if (Todo.add(text)) { clear(); list.positionViewAtBeginning() }
        Keys.onEscapePressed: { clear(); root.back() }
        Mono { k: root.k; visible: !entry.text; anchors.verticalCenter: parent.verticalCenter; x: entry.activeFocus ? 16 : 0; text: entry.activeFocus ? "fri 18:00 call home" : "a new order"; color: root.c.muted; font.pixelSize: 16 }
        // What it understood of the day and the time.
        Tag { id: told; k: root.k; visible: entry.text; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: entry.read.day ? Settings.date(new Date(entry.read.day + "T12:00"), "ddd d MMM").toLowerCase() : "enter" }
    }
    Dash { k: root.k; y: 41; width: parent.width }

    ListView {
        id: list
        y: 42
        width: parent.width; height: parent.height - y
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel { values: Todo.all }
        delegate: Item {
            id: task
            required property var modelData
            readonly property bool next: modelData === Todo.next
            readonly property bool edited: root.editing === modelData
            width: list.width; height: 42
            HoverHandler { id: over }
            Rectangle { visible: task.next || over.hovered; width: parent.width; height: 41; color: task.next ? root.c.lit : root.c.card }
            Rectangle { visible: task.next; width: 3; height: 41; color: root.c.acc }
            Mono {
                k: root.k
                x: 14; anchors.verticalCenter: parent.verticalCenter
                text: task.modelData.done ? "[x]" : box.containsMouse ? "[·]" : "[ ]"
                color: task.modelData.done || box.containsMouse ? root.c.accText : root.c.muted
                font.pixelSize: 16
                MouseArea { id: box; anchors { fill: parent; margins: -10 } hoverEnabled: true; onClicked: task.modelData.done ? Todo.untick(task.modelData) : Todo.tick(task.modelData) }
            }
            Mono {
                k: root.k
                visible: !task.edited
                x: 56; anchors.verticalCenter: parent.verticalCenter
                width: due.x - x - 14
                text: task.modelData.what
                color: task.modelData.done ? root.c.muted : root.c.fg
                font { pixelSize: 16; bold: task.next; strikeout: task.modelData.done; underline: words.containsMouse }
                MouseArea { id: words; anchors { fill: parent; topMargin: -10; bottomMargin: -10 } hoverEnabled: true; onClicked: { root.before = root.before ?? root.parent; root.editing = task.modelData } }
            }
            Loader {
                active: task.edited
                x: 56; width: parent.width - x - 14; height: 41
                sourceComponent: Field {
                    text: task.modelData.text
                    Component.onCompleted: { forceActiveFocus(); cursorPosition = length }
                    onAccepted: if (Todo.change(task.modelData, text)) root.back()
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 2; color: root.c.acc }
                }
            }
            Mono {
                id: due
                k: root.k
                visible: !task.edited
                anchors { right: parent.right; rightMargin: 44; verticalCenter: parent.verticalCenter }
                text: task.modelData.done ? "" : Due.until(task.modelData, clock.date, Settings.date, Settings.time)
                color: text === "late" ? root.c.warn : task.next ? root.c.accText : root.c.muted
                font.pixelSize: 16
            }
            Rectangle {
                visible: !task.edited
                anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                width: 30; height: 30
                color: gone.containsMouse ? root.c.warn : "transparent"
                Mono { k: root.k; anchors.centerIn: parent; text: "×"; color: gone.containsMouse ? root.c.onWarn : over.hovered ? root.c.fg : root.c.muted; font.pixelSize: 18 }
                MouseArea { id: gone; anchors.fill: parent; hoverEnabled: true; onClicked: Todo.remove(task.modelData) }
            }
            Dash { k: root.k; y: 41; width: parent.width }
        }
    }
}
