import QtQuick

// The ground of a panel or of the bar. `ink`: that of the bar.
Rectangle {
    required property var c
    property bool ink: false
    color: ink ? c.ground : c.bg
}
