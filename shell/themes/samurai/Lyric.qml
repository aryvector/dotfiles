import QtQuick
import qs.core
import qs.services
import "kit.js" as Kit

// The line that is sung, on a slab that cuts the foot of the hour. Not there while only the music plays.
Item {
    id: root
    required property var s
    property real most: 1180
    visible: Lyrics.here && !!Lyrics.line && Look.shows("music")
    width: Math.min(most, line.implicitWidth + 96); height: 62
    Draw { anchors.fill: parent; pad: 10; on: [root.s, root.width]; draw: (c, w, h) => Kit.slab(c, [[20, 0], [w, 0], [w - 20, h], [0, h]], { fill: root.s.plate, hi: [[24, 3], [w - 6, 3]], hic: Kit.C.red }) }
    Big { id: line; s: root.s; x: 46; width: Math.min(implicitWidth, root.most - 92); anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 34; text: Lyrics.line }
}
