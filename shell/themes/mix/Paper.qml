import QtQuick
import qs.core

// What she writes on: a squared sheet with punch holes by day, a steamed window by night. Its glow and its shadow stand outside.
Item {
    id: root
    property bool holes: true
    property bool lines: true
    property bool cold: true           // snow may lie on it
    BorderImage {
        readonly property int out: Look.light ? 4 : 32
        readonly property int side: Look.light ? 44 : Math.min(116, 8 * Math.floor((root.height / 2 + 32) / 8))
        x: -out; y: -out
        width: root.width + (Look.light ? 16 : 64); height: root.height + (Look.light ? 16 : 64)
        source: Qt.resolvedUrl(`art/${Look.light ? "day" : "night"}/paper.png`)
        border { left: side; right: side; top: side; bottom: side }
        horizontalTileMode: BorderImage.Repeat; verticalTileMode: BorderImage.Repeat
        smooth: false
    }
    Item {
        visible: Look.light && root.lines
        anchors { fill: parent; margins: 8 }
        clip: true
        Row { Repeater { model: Look.light && root.lines ? Math.ceil(root.width / 1300) : 0; Art { name: "grid"; paper: true } } }
    }
    Repeater {
        model: Look.light && root.holes ? 4 : 0
        Art { required property int index; name: "hole"; paper: true; x: 8; y: 2 * Math.round((14 + index * (root.height - 52) / 3) / 2) }
    }
    Art { visible: !Look.light && root.lines && root.width > 700 && root.height > 140; name: visible ? "drops" : ""; x: root.width - 640; y: 2 * Math.round(root.height / 6) }
    Snow { visible: root.cold && !Look.light && (code >= 71 && code <= 77 || code === 85 || code === 86); x: -8; width: root.width + 16 }
}
