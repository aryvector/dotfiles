import QtQuick

// A card on the mat: a thick line, round corners and a hard shadow. Give it `head` for the line "// name" with a fact at
// its end. What stands in it is counted from `pad` inside.
Item {
    id: root
    required property var t
    required property var c
    property color shadow: c.shade
    property color fill: c.card
    property color edge: c.edge
    property real by: 8            // how far the shadow falls
    property real corner: 18
    property bool stops: false     // a click beside its buttons is not a click elsewhere
    property string head
    property string fact           // StyledText: only our own words
    property real pad: 24          // from the edge to what stands in it
    default property alias content: inside.data
    readonly property real inner: width - 2 * pad

    Rectangle { x: root.by; y: root.by; width: root.width; height: root.height; radius: root.corner; color: root.shadow }
    Rectangle { anchors.fill: parent; radius: root.corner; color: root.fill; border { width: 3; color: root.edge } }
    MouseArea { anchors.fill: parent; enabled: root.stops }
    Mono { t: root.t; visible: text; x: root.pad; y: root.pad - 3; text: root.head ? "// " + root.head : ""; color: root.c.muted; font { pixelSize: 15; letterSpacing: 1.1 } }
    Mono { t: root.t; visible: text; anchors { right: parent.right; rightMargin: root.pad } y: root.pad - 3; textFormat: Text.StyledText; text: root.fact; color: root.c.muted; font { pixelSize: 15; letterSpacing: 1.1 } }
    Item { id: inside; x: root.pad; y: root.head ? root.pad + 28 : 20; width: root.inner; height: root.height - y - 20 }
}
