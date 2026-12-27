import QtQuick

// A headline that gives way: as large as its room allows, and cut only where even the least size is too wide.
Display {
    id: root
    property real room: 0
    property int most: 84
    property int least: 30
    width: Math.min(implicitWidth, room)
    elide: Text.ElideRight
    maximumLineCount: 1
    font.pixelSize: Math.max(least, Math.min(most, Math.floor(100 * room / Math.max(1, full.advanceWidth))))
    TextMetrics { id: full; text: root.text; font { family: root.t.fonts.display; capitalization: Font.AllUppercase; pixelSize: 100 } }
}
