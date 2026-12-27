import QtQuick
import qs.core

// A drawing of a bar. The one that ends in -ink is for a pale ground.
Image {
    property url from            // the folder with the drawings of the theme
    property string name
    property bool pale: Look.light
    property int size: 24
    readonly property real fine: size * Math.max(1, Math.min(Screen.height / 1440, Screen.width / 2000))
    width: size; height: size
    source: name ? `${from}${name}${pale ? "-ink" : ""}.svg` : ""
    sourceSize: Qt.size(fine, fine)
}
