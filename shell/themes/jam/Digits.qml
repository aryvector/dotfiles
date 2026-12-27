import QtQuick

// A time in jam: "10:24", the colon as two daisies. `day`: on bright bread. Otherwise it lies on cream, or nobody could read it.
Row {
    id: root
    required property var t
    property bool day: false
    property string text
    property real high: 404
    readonly property real gap: -high * .055
    height: high
    Repeater {
        model: root.text.length
        Item {
            id: place
            required property int index
            readonly property string sign: root.text[index] ?? ""
            readonly property bool dots: sign === ":"
            width: dots ? root.high * .27 : digit.width + 2 * root.gap
            height: root.high
            Image {
                id: digit
                visible: !place.dots
                x: root.gap; y: (place.index % 2 ? -1 : 1) * root.high * .015
                height: root.high * (place.sign === "4" ? 1.04 : 1); width: height * implicitWidth / Math.max(1, implicitHeight)
                source: place.dots || !/\d/.test(place.sign) ? "" : root.t.dir + "art/" + place.sign + (root.day ? "" : "-night") + ".png"
                smooth: true; mipmap: root.high < 280; sourceSize.height: mipmap ? 256 : 0      // its own size: one texture cannot be both
            }
            Art { visible: place.dots; t: root.t; night: !root.day; name: place.dots ? "daisy" : ""; width: root.high * .27; y: root.high * .22 }
            Art { visible: place.dots; t: root.t; night: !root.day; name: place.dots ? "daisy" : ""; width: root.high * .27; y: root.high * .55; rotation: 70 }
        }
    }
}
