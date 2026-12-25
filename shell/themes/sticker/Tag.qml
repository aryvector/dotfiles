import QtQuick

// Letters with a hard chartreuse shadow. Not cut to the height of a line: the numerals fill it.
Item {
    id: root
    required property var t
    property string text
    property color ink: t.dark.fg
    property real size: 236
    implicitWidth: top.implicitWidth + 0.038 * size
    implicitHeight: size
    component Numerals: Mono {
        t: root.t
        text: root.text
        elide: Text.ElideNone
        lineHeight: root.size; lineHeightMode: Text.FixedHeight
        renderType: Text.QtRendering
        renderTypeQuality: Text.VeryHighRenderTypeQuality
        font { pixelSize: root.size; bold: true; letterSpacing: -0.03 * root.size }
    }
    Numerals { x: 0.038 * root.size; y: x; color: root.t.dark.acc }
    Numerals { id: top; color: root.ink }
}
