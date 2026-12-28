import QtQuick

// The ground of the two panels: ice in three steps.
Rectangle {
    id: root
    required property var c
    color: c.barC
    Rectangle { width: parent.width; height: Math.round(parent.height * 0.4); color: root.c.barB }
    Rectangle { y: Math.round(parent.height * 0.8); width: parent.width; height: parent.height - y; color: root.c.barD }
    Rectangle { width: parent.width; height: 2; color: root.c.barA }
}
