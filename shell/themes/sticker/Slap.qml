import QtQuick

// One of the stickers in stick/, by its name: a switch, a timer, a box. `off` is the place it has left on its sheet.
Image {
    required property var t
    property string name
    property bool off: false
    property bool light: true
    height: width
    source: name ? t.dir + "stick/" + name + (off ? light ? "-off" : "-off-night" : "") + ".svg" : ""
    sourceSize: Qt.size(width, width)
}
