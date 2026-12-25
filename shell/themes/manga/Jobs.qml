import QtQuick
import qs.services

// The to-do list to work with: write one in the field, tick, change, throw away.
Item {
    id: root
    required property var s
    property string editing: ""          // the line of the file that is being changed
    readonly property int pitch: 50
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
        selectedTextColor: root.s.black
        font { family: root.s.serif; pixelSize: 24 }
        cursorDelegate: Rectangle { visible: field.activeFocus; width: 4; color: root.s.accText }
        Serif { visible: !field.text; anchors.fill: parent; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.muted; font.pixelSize: 24; text: field.hint }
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
        width: parent.width; height: 44
        color: root.s.bg
        border { width: 3; color: entry.activeFocus ? root.s.accText : root.s.fg }
        Dela { x: 11; anchors.verticalCenter: parent.verticalCenter; s: root.s; color: root.s.accText; font.pixelSize: 24; text: "+" }
        Field {
            id: entry
            x: 40
            width: parent.width - 52 - (soon.text ? soon.implicitWidth + 12 : 0); height: parent.height
            hint: "fri 9:30 dentist"
            onAccepted: if (Todo.add(text)) clear()
            Keys.onEscapePressed: { clear(); root.done() }
        }
        Mono { id: soon; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } s: root.s; color: root.s.accText; font.pixelSize: 16; text: entry.text ? root.meant(entry.text) || "enter ↵" : "" }
    }
    ListView {
        id: list
        y: 48
        width: parent.width; height: root.height - y - 22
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
            Rectangle { visible: over.hovered; anchors.fill: parent; color: root.s.ghost }
            Rectangle { y: 13; width: 24; height: 24; color: job.task.done ? root.s.acc : "transparent"; border { width: 3; color: box.containsMouse ? root.s.accText : root.s.fg } }
            MouseArea { id: box; width: 38; height: parent.height; hoverEnabled: true; onClicked: job.task.done ? Todo.untick(job.task) : Todo.tick(job.task) }
            Serif {
                visible: !job.changes
                x: 40
                width: due.x - x - 10; height: 48
                verticalAlignment: Text.AlignVCenter
                s: root.s
                color: job.task.done ? root.s.muted : root.s.fg
                font { pixelSize: 24; strikeout: job.task.done }
                text: job.task.what
                MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: root.editing = job.task.raw }
            }
            Loader {
                active: job.changes
                x: 40
                width: due.x - x - 10; height: 48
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
                anchors { right: parent.right; rightMargin: over.hovered ? 34 : 0; verticalCenter: parent.verticalCenter }
                s: root.s
                color: Todo.late(job.task) || job.changes ? root.s.accText : root.s.muted
                font.pixelSize: 16
                text: job.changes ? "enter ↵" : job.task.done ? "done" : (Todo.late(job.task) ? "late · " : "") + root.when(job.task)
            }
            Dela { visible: over.hovered; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } s: root.s; color: bin.containsMouse ? root.s.accText : root.s.fg; font.pixelSize: 22; text: "×" }
            MouseArea { id: bin; anchors { right: parent.right; top: parent.top; bottom: parent.bottom } width: 34; hoverEnabled: true; onClicked: Todo.remove(job.task) }
            Poly { y: root.pitch - 2; points: [[0, 0], [job.width, 0]]; stroke: root.s.muted; thick: 2; dashed: true }
        }
    }
    Serif { visible: !Todo.all.length; y: 52; height: root.pitch; verticalAlignment: Text.AlignVCenter; s: root.s; font.pixelSize: 26; text: "Nothing to do." }
    readonly property int below: Todo.all.length - Math.round((list.contentY + list.height) / pitch)
    Mono { visible: root.below > 0; anchors { right: parent.right; bottom: parent.bottom } s: root.s; color: root.s.muted; font.pixelSize: 16; text: root.below + " more ↓" }
}
