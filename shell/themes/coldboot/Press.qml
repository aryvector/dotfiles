import QtQuick

// A button: a sign of art/, words, or both. `on`: it stays pressed in.
Plate {
    id: root
    required property var t
    property string text
    property string art
    property bool bold: false
    property bool usable: true
    property bool dots: false            // the one that Enter means: a dotted line in it
    signal clicked
    implicitWidth: row.implicitWidth + 32
    width: implicitWidth
    height: 52
    hot: over.containsMouse && usable && !over.pressed
    Row {
        id: row
        x: Math.round((root.width - width) / 2) + (over.pressed ? 2 : 0); y: Math.round((root.height - height) / 2) + (over.pressed ? 2 : 0)
        spacing: 10
        opacity: root.usable ? 1 : 0.5
        Art { visible: root.art; name: root.art; night: !!root.c.night; anchors.verticalCenter: parent.verticalCenter }
        Mono { visible: root.text; t: root.t; bold: root.bold; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, Math.max(0, root.width - 16 - (root.art ? 42 : 0))); text: root.text; color: root.c.fg }
    }
    Repeater {
        model: root.dots ? 4 : 0
        Image {
            required property int index
            readonly property bool side: index > 1
            x: index === 3 ? root.width - 12 : 10; y: index === 1 ? root.height - 12 : 10
            width: side ? 2 : root.width - 20; height: side ? root.height - 20 : 2
            fillMode: Image.Tile; horizontalAlignment: Image.AlignLeft; verticalAlignment: Image.AlignTop
            smooth: false
            source: `data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' width='4' height='4'><path d='M0 0h2v2h-2z' fill='%23${String(root.c.edge).slice(-6)}'/></svg>`
        }
    }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; enabled: root.usable; onClicked: root.clicked() }
}
