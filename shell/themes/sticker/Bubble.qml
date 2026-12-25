import QtQuick
import QtQuick.Shapes

// A speech bubble with the white edge of a sticker. The tail points to the left or to the right. With `sings` it is wide and
// holds the words of the song: what is sung in large, what comes next below. The lock uses it too, and has no qs.core.
Item {
    id: root
    required property var t
    property string text           // large, Japanese
    property string says           // small, below it
    property bool west: false
    property bool sings: false
    property bool fades: false
    property real broad: 700       // how wide it is then
    readonly property var c: t.dark
    readonly property real wide: sings ? broad : Math.max(342, big.implicitWidth + 96)
    // How many letters of the mono face the line takes: a Japanese one counts for almost two.
    readonly property int cells: [...text].reduce((n, letter) => n + (letter > "\u2e80" ? 1.67 : 1), 0)
    readonly property real most: [38, 30, 25].find((size, i) => cells <= (i + 1) * 0.88 * (wide - 70) / (0.6 * size)) ?? 25
    width: wide + 40; height: 216
    readonly property string path: {
        const w = wide + 4, a = w - 36;
        if (sings && west) return `M40 16H${a}Q${w} 16 ${w} 52V112Q${w} 148 ${a} 148H40Q4 148 4 112V104L-34 112L4 76V52Q4 16 40 16Z`;
        return `M40 16H${a}Q${w} 16 ${w} 52V112Q${w} 148 ${a} 148` + (west ? "H150L50 200L86 148" : `H${w - 66}L${w - 30} 200L${w - 130} 148`) + "H40Q4 148 4 112V52Q4 16 40 16Z";
    }
    Shape {
        x: 12; y: 6
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: root.c.white; strokeWidth: 18; joinStyle: ShapePath.RoundJoin; fillColor: root.c.white; PathSvg { path: root.path } }
        ShapePath { strokeColor: root.c.ink; strokeWidth: 5; joinStyle: ShapePath.RoundJoin; fillColor: root.c.cream; PathSvg { path: root.path } }
    }
    Text {
        id: big
        x: 16 + (root.wide - width) / 2; y: root.sings ? 22 : 24
        width: root.sings ? root.wide - 60 : implicitWidth
        height: root.sings ? 94 : 84
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        wrapMode: root.sings ? Text.Wrap : Text.NoWrap
        maximumLineCount: root.most < 30 ? 3 : 2
        elide: root.sings ? Text.ElideRight : Text.ElideNone
        text: root.text
        textFormat: Text.PlainText
        color: root.c.ink
        lineHeight: root.sings ? 0.88 : 1
        font { family: root.sings && !/[\u2e80-\u9fff]/.test(root.text) ? root.t.fonts.mono : "Noto Sans CJK JP"; weight: root.sings && root.text !== "♪" ? Font.Bold : Font.Black; pixelSize: !root.sings || root.text === "♪" ? 60 : root.most }
        // A new line fades in, once.
        onTextChanged: if (root.fades && root.visible) fade.restart()
        NumberAnimation on opacity { id: fade; running: false; from: 0; to: 1; duration: 200 }
    }
    Mono { t: root.t; x: 16 + (root.wide - width) / 2; y: root.sings ? 121 : 116; width: Math.min(implicitWidth, root.wide - 30); text: root.says; color: root.sings ? "#5c594f" : root.c.ink; font { pixelSize: 17; bold: true } }
}
