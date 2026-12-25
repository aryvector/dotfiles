import QtQuick
import Quickshell
import qs.core
import "words.js" as Words

// The time in words, from top to bottom.
Item {
    id: root
    required property var t
    readonly property var k: Object.assign({}, t, { c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark })
    readonly property string words: Words.time(clock.date)
    // Two to eight signs in one length: the long hours are written smaller.
    readonly property real pitch: Math.min(97, 508 / words.length)
    // On its own desktop it stands on paper, day and night. In a mix it follows the look.
    readonly property color ink: Themes.now.theme === "ink" ? k.dark.bg : k.c.fg
    implicitWidth: 100
    implicitHeight: 508
    transformOrigin: Item.TopLeft
    Written { anchors.horizontalCenter: parent.horizontalCenter; k: root.k; words: root.words; pitch: root.pitch; color: root.ink; font.pixelSize: root.pitch * 0.95 }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
