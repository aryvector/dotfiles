import QtQuick
import qs.services

// The to-do list to work with: write one in the field, tick, change, throw away. `tall` is the room for the lines.
Item {
    id: root
    required property var s
    property real tall: 300
    property string editing: ""          // the line of the file that is being changed
    readonly property int open: Todo.tasks.length
    implicitHeight: 80 + tall
    function add() { entry.forceActiveFocus() }
    signal done                          // the keys go back

    component Field: TextInput {
        id: field
        property string hint
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        maximumLength: 300
        color: root.s.fg
        selectionColor: root.s.acc
        selectedTextColor: root.s.onSlab
        font { family: root.s.serif; pixelSize: 23 }
        cursorDelegate: Item { visible: field.activeFocus; width: 12; Rectangle { x: 1; anchors { bottom: parent.bottom; bottomMargin: 2 } width: 11; height: 3; color: root.s.accText } }
        Serif { visible: !field.text; anchors.fill: parent; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted; font.pixelSize: 23; text: field.hint }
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

    Section { width: parent.width; s: root.s; title: "to do"; lit: root.open > 0; count: root.open ? root.open + " left" : "nothing left" }
    Item {
        y: 30
        width: parent.width; height: 50
        Mono { height: 49; width: 24; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.accText; font.pixelSize: 22; text: "+" }
        Field {
            id: entry
            x: 52
            width: parent.width - 52 - soon.implicitWidth - 16; height: 49
            hint: "fri 9:30 dentist"
            onAccepted: if (Todo.add(text)) clear()
            Keys.onEscapePressed: { clear(); root.done() }
        }
        Mono { id: soon; anchors { right: parent.right; rightMargin: 8 } height: 49; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.accText; text: entry.text ? root.meant(entry.text) || "enter adds it" : "" }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: entry.activeFocus ? root.s.acc : root.s.muted }
    }
    ListView {
        id: list
        y: 80
        width: parent.width; height: root.tall
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: Todo.all.length       // a number: the list stays where it is when one changes
        delegate: Item {
            id: job
            required property int index
            readonly property var task: Todo.all[index] ?? { what: "", text: "", raw: "", done: false, when: null }
            readonly property bool next: task === Todo.next
            readonly property bool changes: !!root.editing && root.editing === task.raw
            width: list.width; height: 50
            Rectangle { anchors.fill: parent; visible: job.next || over.hovered; color: job.next ? Qt.alpha(root.s.acc, 0.08) : root.s.ghost }
            HoverHandler { id: over }
            Mono { height: 49; verticalAlignment: Text.AlignVCenter; s: root.s; color: job.task.done || box.containsMouse ? root.s.accText : root.s.muted; text: job.task.done ? "[x]" : "[ ]" }
            MouseArea { id: box; width: 46; height: 50; hoverEnabled: true; onClicked: job.task.done ? Todo.untick(job.task) : Todo.tick(job.task) }
            Serif {
                visible: !job.changes
                x: 52
                width: due.x - x - 14; height: 49
                verticalAlignment: Text.AlignVCenter
                s: root.s
                color: job.task.done ? root.s.muted : root.s.fg
                font { pixelSize: 23; strikeout: job.task.done }
                text: job.task.what
                MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: root.editing = job.task.raw }
            }
            Loader {
                active: job.changes
                x: 52
                width: due.x - x - 14; height: 49
                sourceComponent: Field {
                    text: job.task.text
                    Component.onCompleted: { forceActiveFocus(); selectAll() }
                    onAccepted: { Todo.change(job.task, text); root.editing = ""; root.done() }
                    onActiveFocusChanged: if (!activeFocus) root.editing = ""
                    Keys.onEscapePressed: { root.editing = ""; root.done() }
                }
            }
            Mono {
                id: due
                anchors { right: away.left; rightMargin: 6 }
                height: 49
                verticalAlignment: Text.AlignVCenter
                s: root.s
                color: job.next || Todo.late(job.task) ? root.s.accText : root.s.muted
                text: job.changes ? "enter keeps it" : (Todo.late(job.task) ? "late · " : "") + (job.task.done ? "done" : root.when(job.task))
            }
            Mono { id: away; anchors.right: parent.right; width: 34; height: 49; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; s: root.s; color: bin.containsMouse ? root.s.accText : root.s.muted; font.pixelSize: 20; text: over.hovered ? "×" : "" }
            MouseArea { id: bin; anchors { right: parent.right; top: parent.top; bottom: parent.bottom } width: 38; hoverEnabled: true; onClicked: Todo.remove(job.task) }
            Dash { anchors.bottom: parent.bottom; width: parent.width; ink: root.s.light ? root.s.muted : root.s.line }
        }
    }
    Serif { visible: !Todo.all.length; y: 80; height: 50; x: 52; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted; font.pixelSize: 23; text: "nothing to do." }
    readonly property int below: Todo.all.length - Math.round((list.contentY + list.height) / 50)
    Mono { visible: root.below > 0; anchors { right: parent.right; top: list.bottom; topMargin: 6 } s: root.s; color: root.s.muted; text: root.below + " more ↓" }
}
