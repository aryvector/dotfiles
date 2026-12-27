import QtQuick
import Quickshell

// A strawberry, a rabbit, a daisy: cut out of the picture of the table, or the ones that belong to the theme where that picture is not there.
Image {
    id: root
    required property var t
    property string name
    property bool night: false          // in the light of the lamp
    property bool own: false
    readonly property url hers: "file://" + (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/aryshell/jam/bits/" + name + (night ? "-night.png" : ".png")
    height: width * implicitHeight / Math.max(1, implicitWidth)
    source: !name ? "" : own ? t.dir + "art/" + name + (night ? "-night.png" : ".png") : hers
    sourceSize.width: Math.ceil(width * 1.5)
    asynchronous: true
    smooth: true
    onStatusChanged: if (status === Image.Error && !own) own = true
}
