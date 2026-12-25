import QtQuick
import "hair.js" as Red

// The password: one eye opens for each character, and the caret is a short red hair. Sixteen at most, so that nobody can
// count a long one. With `wrong` all of them are red.
Item {
    id: root
    required property var k
    property int typed: 0
    property bool wrong: false
    property bool asking: true
    property real size: 64
    readonly property int many: Math.min(16, typed)
    readonly property real step: Math.min(size * 1.16, (width - 50) / Math.max(1, many))
    height: size * 1.2

    Repeater {
        model: root.many
        Image {
            required property int index
            readonly property real w: Math.min(root.size, root.step * 0.95) * 1.9
            x: root.step * (index + 0.5) - width / 2
            y: (root.height - height) / 2
            width: w; height: w
            smooth: true; mipmap: true
            source: root.wrong ? "art/eye-here.png" : "art/eye-open.png"
        }
    }
    // With nothing typed the first one is still shut.
    Image {
        visible: !root.many
        x: root.size / 2 - width / 2; y: (root.height - height) / 2
        width: root.size * 1.9; height: width
        smooth: true; mipmap: true
        source: "art/eye-shut.png"
    }
    Hair {
        visible: root.asking
        x: (root.many ? root.step * root.many : root.size) + 14
        width: 12; height: root.height
        thick: 4.5
        path: Array.from({ length: 20 }, (_, i) => Qt.point(5 + 3 * Math.sin(i * 0.45), root.height * i / 19))
    }
}
