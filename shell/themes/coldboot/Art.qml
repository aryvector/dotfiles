import QtQuick

// A drawing of art/ (made by draw.py), `size` pixels of the screen for each of its own. A sign ("s-…") has another line by night.
Image {
    property string name
    property real size: 2
    property bool night: false
    source: name ? Qt.resolvedUrl(`art/${name}${night && name.startsWith("s-") ? "-night" : ""}.png`) : ""
    width: size * implicitWidth; height: size * implicitHeight
    smooth: false
}
