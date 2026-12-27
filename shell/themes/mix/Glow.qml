import QtQuick

// Light that falls off in dots around what it is a child of. `lit`: around something small and bright.
BorderImage {
    property bool lit: false
    readonly property int out: lit ? 24 : 40
    anchors { fill: parent; margins: -out }
    source: Qt.resolvedUrl(`art/night/${lit ? "glint" : "glow"}.png`)
    border { left: out + 16; right: out + 16; top: out + 16; bottom: out + 16 }
    horizontalTileMode: BorderImage.Repeat; verticalTileMode: BorderImage.Repeat
    smooth: false
}
