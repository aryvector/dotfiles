import QtQuick

// A picture of strip.js, two pixels of the screen for each of its own.
Image {
    property var one               // { w, h, source }
    width: 2 * (one?.w ?? 0); height: 2 * (one?.h ?? 0)
    source: one?.source ?? ""
    sourceSize: Qt.size(one?.w ?? 0, one?.h ?? 0)
    smooth: false
}
