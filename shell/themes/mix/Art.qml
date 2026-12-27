import QtQuick
import qs.core

// A fixed drawing of art/, two pixels of the screen for each of its own. `paper`: a thing of hers, which has a day version.
Image {
    property string name
    property bool paper: false
    source: name ? Qt.resolvedUrl(`art/${paper && Look.light ? "day" : "night"}/${name}.png`) : ""
    width: 2 * implicitWidth; height: 2 * implicitHeight
    smooth: false
}
