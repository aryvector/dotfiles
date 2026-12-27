import QtQuick

// Two buttons for the pages of a month, and "today" beside them once it is another one.
Row {
    id: root
    required property var t
    required property var c
    property bool away: false
    signal turned(int by)
    signal back
    spacing: 8
    Push { visible: root.away; t: root.t; c: root.c; size: 17; text: "today"; onClicked: root.back() }
    Repeater {
        model: ["back", "on"]
        Push { required property string modelData; required property int index; width: 40; t: root.t; c: root.c; size: 17; sign: modelData; onClicked: root.turned(2 * index - 1) }
    }
}
