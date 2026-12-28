import QtQuick

// Snow that lies on the upper edge of what it is a child of. `low`: on a panel.
BorderImage {
    property bool low: false
    readonly property int high: low ? 12 : 16
    anchors { left: parent?.left; right: parent?.right; leftMargin: 4; rightMargin: 4 }
    y: -high + 4
    height: high
    source: Qt.resolvedUrl(`art/lies${low ? "-low" : ""}.png`)
    border { left: 24; right: 24 }
    horizontalTileMode: BorderImage.Repeat
    smooth: false
}
