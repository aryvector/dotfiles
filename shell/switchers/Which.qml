import QtQuick
import qs.core

// Which themes to go through: all of them on one page, the same for every face. One that is off stays built, it is only passed by.
Item {
    id: root
    readonly property int across: Switch.across
    readonly property int rows: Math.ceil(Switch.themes.length / across)
    readonly property real pitch: Math.min(352, 1130 / rows)
    readonly property int high: Math.min(248, pitch - 66)

    Rectangle { anchors.fill: parent; color: "#0e0e0e" }
    Item {
        width: 2560; height: 1440
        anchors.horizontalCenter: parent.horizontalCenter
        scale: Math.min(1, root.width / width)

        Serif { x: 100; y: 56; text: "Which themes do you want to go through?"; font { italic: true; pixelSize: 58 } }
        Mono {
            anchors { right: parent.right; rightMargin: 100 }
            y: 92
            font.pixelSize: 18
            color: Switch.note ? "#c6ff00" : "#8a8a8a"
            text: Switch.note || `${Switch.mine.length} of ${Switch.themes.length} are on`
        }

        Repeater {
            model: Switch.themes
            Item {
                id: card
                required property var modelData
                required property int index
                readonly property bool off: Switch.off(modelData)
                readonly property bool worn: modelData.id === Themes.now.theme
                x: 100 + 480 * (index % root.across); y: 180 + root.pitch * Math.floor(index / root.across)
                width: 440; height: root.high + 50

                Rectangle { anchors { fill: picture; margins: -5 } visible: card.index === Switch.spot; color: "transparent"; border { width: 5; color: "#c6ff00" } }
                Rectangle {
                    id: picture
                    width: parent.width; height: root.high
                    color: card.modelData.dark?.bg ?? "#151515"
                    opacity: card.off ? over.hovered ? 0.4 : 0.22 : 1
                    border { width: 1; color: "#2a2a2a" }
                    Image { anchors { fill: parent; margins: 1 } source: Switch.still(card.modelData.id).url; sourceSize.width: 880; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false }
                }
                Rectangle {
                    id: box
                    y: root.high + 14
                    width: 28; height: 28
                    color: card.off ? "transparent" : "#c6ff00"
                    border { width: 2; color: card.off ? "#8a8a8a" : "#c6ff00" }
                    Mono { visible: !card.off; anchors.centerIn: parent; text: "✓"; color: "#0e0e0e"; font { pixelSize: 20; bold: true } }
                }
                Mono { x: 42; anchors.verticalCenter: box.verticalCenter; text: card.modelData.name; color: card.off ? "#8a8a8a" : "#e8e6df"; font { pixelSize: 20; bold: true } }
                Mono { anchors { right: parent.right; verticalCenter: box.verticalCenter } text: card.worn ? "you are here" : card.off ? "off" : ""; font.pixelSize: 16 }
                HoverHandler { id: over }
                TapHandler { onTapped: Switch.flip(card.index) }
            }
        }

        Row {
            x: 100; y: 1386
            spacing: 34
            Cap { size: 18; keys: ["↑", "↓", "←", "→"]; says: "go" }
            Cap { size: 18; keys: ["space"]; says: "on or off"; onClicked: Switch.flip(Switch.spot) }
            Cap { size: 18; keys: ["a"]; says: "all on"; onClicked: Switch.everyone() }
            Cap { size: 18; keys: ["esc"]; says: "back to the switcher"; onClicked: Switch.back() }
        }
    }
}
