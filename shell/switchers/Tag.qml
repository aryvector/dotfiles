import QtQuick

// One of several to choose from.
Rectangle {
    id: root
    property string text
    property bool on: false
    property bool aimed: false     // the keys are on it
    signal clicked
    width: label.width + 30; height: 36
    color: on ? "#e8e6df" : "transparent"
    border { width: aimed ? 3 : 1; color: aimed ? "#c6ff00" : on ? "#e8e6df" : "#555555" }
    Mono { id: label; anchors.centerIn: parent; text: root.text; color: root.on ? "#0e0e0e" : "#8a8a8a"; font.bold: root.on }
    TapHandler { onTapped: root.clicked() }
}
