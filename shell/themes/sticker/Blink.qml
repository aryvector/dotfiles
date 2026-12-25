import QtQuick

// The mascot, a block cursor with feet. `mood`: idle, look, busy, music, alert, sleep, sad.
Image {
    required property var t
    property bool light: false
    property string mood: "idle"
    width: 64; height: width
    source: t.dir + "blink/" + mood + (light ? "-light" : "") + ".svg"
    sourceSize: Qt.size(width * 1.34, height * 1.34)
    smooth: true
}
