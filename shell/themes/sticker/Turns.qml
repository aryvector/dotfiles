import QtQuick

// Two round buttons for the pages of a month, and "today" beside them once it is another one.
Row {
    id: root
    required property var t
    required property var c
    property bool away: false
    signal turned(int by)
    signal back
    spacing: 8
    Pill { visible: root.away; t: root.t; c: root.c; button: true; text: "today"; onClicked: root.back() }
    Repeater {
        model: ["‹", "›"]
        Pill { required property string modelData; required property int index; width: 40; t: root.t; c: root.c; size: 17; button: true; text: modelData; onClicked: root.turned(2 * index - 1) }
    }
}
