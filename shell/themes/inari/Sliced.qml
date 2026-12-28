import QtQuick

// Writing that was cut by the blade: the halves stand apart, and there is light in between.
Item {
    id: root
    required property var t
    property string text
    property int size: 430
    property color ink
    property real apart: size * 0.0256
    property bool glow: true
    readonly property real tilt: -Math.atan2(size * 0.276, Math.max(1, width)) * 180 / Math.PI     // from the lower left to the upper right
    width: word.implicitWidth; height: size * 0.92
    component Half: Item {
        id: part
        property bool upper: true
        // A box whose edge is the cut: turned, and what is in it is turned back.
        x: root.width / 2 + (upper ? 1 : -1) * root.apart; y: root.height * 0.51 + (upper ? -0.64 : 0.64) * root.apart
        rotation: root.tilt
        transformOrigin: Item.TopLeft
        Item {
            x: -root.width * 1.2; width: root.width * 2.4
            y: part.upper ? -root.height * 1.4 : 0; height: root.height * 1.4
            clip: true
            Item {
                x: root.width * 1.2; y: part.upper ? root.height * 1.4 : 0
                rotation: -root.tilt
                transformOrigin: Item.TopLeft
                Text { x: -root.width / 2; y: -root.height * 0.51 + (root.height - height) / 2; text: root.text; color: root.ink; font: word.font }
            }
        }
    }
    Text { id: word; visible: false; text: root.text; textFormat: Text.PlainText; font { family: root.t.fonts.display; pixelSize: root.size } }
    Half {}
    Half { upper: false }
    Slash {
        readonly property real slope: Math.tan(root.tilt * Math.PI / 180)
        glow: root.glow
        thick: Math.max(3, root.size * 0.0125)
        x1: -root.width * 0.1; y1: root.height * 0.51 - slope * root.width * 0.6; x2: root.width * 1.04; y2: root.height * 0.51 + slope * root.width * 0.54
    }
}
