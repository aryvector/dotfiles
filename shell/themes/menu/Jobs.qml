import QtQuick
import qs.services

// The to-do list to work with: write one in the field, tick, change, throw away. It stands on the leaning sheet.
Item {
    id: root
    required property var t
    readonly property var c: t.now
    property string editing: ""          // the line of the file that is being changed
    readonly property int pitch: 62
    function add() { entry.forceActiveFocus() }
    signal done                          // the keys go back

    component Field: TextInput {
        id: field
        property string hint
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        maximumLength: 300
        color: root.c.fg
        selectionColor: root.c.deep
        selectedTextColor: root.c.white
        font { family: root.t.fonts.mono; pixelSize: 20 }
        cursorDelegate: Rectangle { visible: field.activeFocus; width: 5; color: root.c.accText }
        Text { visible: !field.text; anchors.fill: parent; verticalAlignment: Text.AlignVCenter; text: field.hint; color: root.c.muted; font: field.font }
    }
    // What will become of the words: "sat 26 dec · 09:30".
    function meant(text) {
        const read = Todo.read(text);
        return [read.day ? Settings.date(new Date(read.day + "T12:00"), "ddd d MMM").toLowerCase() : "", read.time ? Settings.time(new Date("2026-01-01T" + read.time)) : ""].filter(part => part).join(" · ");
    }
    function when(task) {
        if (!task.when) return "";
        const now = new Date(), day = d => new Date(d.getFullYear(), d.getMonth(), d.getDate()), far = Math.round((day(task.when) - day(now)) / 86400000);
        return [far === 0 ? "today" : far === 1 ? "tomorrow" : far === -1 ? "yesterday" : Settings.date(task.when, far > 0 && far < 7 ? "ddd" : "d MMM").toLowerCase(), task.time ? Settings.time(task.when) : ""].filter(part => part).join(" ");
    }

    Rectangle {
        width: parent.width; height: 58
        antialiasing: true
        color: "transparent"
        border { width: 3; color: entry.activeFocus ? root.c.accText : root.c.fg }
        Slant {
            lean: -0.2126
            anchors { fill: parent; leftMargin: 20; rightMargin: 20 }
            Display { id: plus; t: root.t; anchors.verticalCenter: parent.verticalCenter; text: "+"; color: root.c.accText; font.pixelSize: 36 }
            Field {
                id: entry
                anchors { left: plus.right; leftMargin: 16; right: soon.left; rightMargin: 12; top: parent.top; bottom: parent.bottom }
                hint: "fri 9:30 dentist"
                onAccepted: if (Todo.add(text)) clear()
                Keys.onEscapePressed: { clear(); root.done() }
            }
            Mono { id: soon; t: root.t; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: entry.text ? root.meant(entry.text) || "enter adds it" : ""; color: root.c.accText; font.pixelSize: 16 }
        }
    }
    ListView {
        id: list
        y: 70
        width: parent.width; height: root.height - y - 30
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: Todo.all.length       // a number: the list stays where it is when one changes
        delegate: Item {
            id: job
            required property int index
            readonly property var task: Todo.all[index] ?? { what: "", text: "", raw: "", done: false, when: null }
            readonly property bool changes: !!root.editing && root.editing === task.raw
            width: list.width; height: root.pitch
            HoverHandler { id: over }
            Rectangle { anchors { fill: parent; bottomMargin: 6 } antialiasing: true; color: over.hovered ? root.c.line : root.c.card; border { width: Todo.late(job.task) ? 2 : 0; color: root.c.accText } }
            Rectangle { x: 16; y: 14; width: 28; height: 28; antialiasing: true; color: job.task.done ? root.c.acc : "transparent"; border { width: 3; color: root.c.fg } }
            MouseArea { width: 56; height: parent.height; onClicked: job.task.done ? Todo.untick(job.task) : Todo.tick(job.task) }
            Mono {
                visible: !job.changes
                t: root.t; up: true
                x: 66
                y: 16
                width: due.x - x - 14
                elide: Text.ElideRight
                lines: 1
                text: job.task.what
                color: job.task.done ? root.c.muted : root.c.fg
                font { pixelSize: 20; strikeout: job.task.done }
                MouseArea { anchors { fill: parent; topMargin: -14; bottomMargin: -14 } cursorShape: Qt.IBeamCursor; onClicked: root.editing = job.task.raw }
            }
            Loader {
                active: job.changes
                x: 66
                width: due.x - x - 14; height: root.pitch - 6
                sourceComponent: Slant {
                    lean: -0.2126
                    Field {
                        anchors.fill: parent
                        text: job.task.text
                        Component.onCompleted: { forceActiveFocus(); selectAll() }
                        onAccepted: { Todo.change(job.task, text); root.editing = ""; root.done() }
                        onActiveFocusChanged: if (!activeFocus) root.editing = ""
                        Keys.onEscapePressed: { root.editing = ""; root.done() }
                    }
                }
            }
            Mono {
                id: due
                t: root.t; up: true
                anchors { right: parent.right; rightMargin: over.hovered ? 58 : 20 }
                y: 18
                text: job.changes ? "enter keeps it" : job.task.done ? "done" : (Todo.late(job.task) ? "late · " : "") + root.when(job.task)
                color: Todo.late(job.task) || job.changes ? root.c.accText : root.c.muted
                font.pixelSize: 16
            }
            Display { visible: over.hovered; t: root.t; anchors { right: parent.right; rightMargin: 20 } y: 12; text: "×"; color: bin.containsMouse ? root.c.accText : root.c.fg; font.pixelSize: 32 }
            MouseArea { id: bin; anchors { right: parent.right; top: parent.top; bottom: parent.bottom } width: 52; hoverEnabled: true; onClicked: Todo.remove(job.task) }
        }
    }
    Display { visible: !Todo.all.length; t: root.t; x: 6; y: 96; text: "nothing to do"; color: root.c.fg; font.pixelSize: 52 }
    readonly property int below: Todo.all.length - Math.round((list.contentY + list.height) / pitch)
    Mono { visible: root.below > 0; t: root.t; up: true; anchors { right: parent.right; bottom: parent.bottom } text: root.below + " more ↓"; color: root.c.muted; font.pixelSize: 16 }
}
