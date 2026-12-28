import QtQuick
import "signs.js" as Signs

// A small sign out of whole pixels, `size` pixels of the screen for each of its own.
Image {
    property string name
    property color ink
    property int size: 2
    readonly property var one: Signs.svg(name, ink)
    width: size * one.w; height: size * one.h
    source: name ? one.source : ""
    sourceSize: Qt.size(one.w, one.h)
    smooth: false
}
