import QtQuick

// What lies under the sheet without a picture: our own stickers, as large as she is.
Item {
    id: root
    required property var t
    property bool upright: false
    Repeater {
        // the sticker, where it lies, how large it is and how it is turned
        model: root.upright ? [["stick/light", 40, 1560, 470, -8], ["icons/steam", 560, 1640, 420, 9], ["stick/heart", 380, 2010, 280, -10], ["stick/music", 890, 1950, 540, -6], ["icons/settings", -60, 2160, 520, 7], ["stick/games", 480, 2240, 460, 8], ["icons/brave", 1020, 1500, 400, -7]]
            : [["stick/light", 1330, 30, 560, -8], ["icons/steam", 1960, 40, 520, 9], ["stick/heart", 1800, 400, 340, -10], ["stick/music", 1180, 560, 620, -6], ["icons/settings", 1850, 620, 700, 7], ["stick/games", 1080, 1040, 560, 8], ["icons/brave", 1640, 1000, 480, -7], ["icons/kitty", 2120, 990, 470, 6]]
        Image {
            required property var modelData
            x: modelData[1]; y: modelData[2]
            width: modelData[3]; height: width; rotation: modelData[4]
            source: root.t.dir + modelData[0] + ".svg"
            sourceSize: Qt.size(width, height)
            asynchronous: true
        }
    }
}
