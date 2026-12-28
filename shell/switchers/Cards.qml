import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import qs.core
import qs.services

// Hand of cards: each theme is a card in your hand. The chosen one is drawn out and shines.
Item {
    id: root
    readonly property var t: Switch.t
    readonly property int count: Switch.entries.length
    readonly property bool move: Themes.now.motion !== "none" && !Busy.on

    Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: "#1d1838" } GradientStop { position: 0.45; color: "#2a2250" } GradientStop { position: 1; color: "#0e0b19" } } }
    Item {
        width: 2560; height: 1440
        anchors.horizontalCenter: parent.horizontalCenter
        scale: Math.min(1, root.width / width)

        Text { x: 90; y: 66; text: Switch.note || "your hand"; textFormat: Text.PlainText; color: Switch.note ? "#f3e4b6" : "#bdb5c9"; font { family: "Oswald"; pixelSize: 30; weight: Font.Light } }
        Text { x: 86; y: 98; text: `${root.count} THEME${root.count === 1 ? "" : "S"}`; color: "#f6f1ea"; font { family: "Anton"; pixelSize: 92 } }

        Repeater {
            model: Switch.entries
            Item {
                id: card
                required property var modelData
                required property int index
                readonly property var t: modelData.t
                readonly property var still: Switch.still(t.id)
                readonly property real part: still.wide / 2560
                readonly property bool on: index === Switch.sel
                readonly property int half: Math.floor(root.count / 2)
                readonly property int off: (index - Switch.sel + root.count + half) % root.count - half      // from the chosen one, the hand goes round
                x: 1065; y: on ? 214 : 640
                width: 430; height: 640
                z: 50 - Math.abs(off)
                Behavior on y { enabled: root.move; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                // The hand turns about a point far below, the drawn card stands straight.
                property real turn: on ? 0 : off * Math.min(6.2, 80 / root.count) + Math.sign(off) * 7
                property real big: on ? 1.36 : 1
                Behavior on turn { enabled: root.move; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                Behavior on big { enabled: root.move; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                transform: [Scale { origin.x: 215; origin.y: 0; xScale: card.big; yScale: card.big }, Rotation { origin.x: 215; origin.y: 1500; angle: card.turn }]

                RectangularShadow { anchors.fill: parent; radius: 26; blur: 46; offset.y: 20; color: "#a0000000" }
                Rectangle {
                    anchors.fill: parent
                    radius: 26; antialiasing: true
                    gradient: Gradient { GradientStop { position: 0; color: "#f3e4b6" } GradientStop { position: 0.3; color: "#a67c39" } GradientStop { position: 0.48; color: "#fff3cf" } GradientStop { position: 0.72; color: "#9a6f30" } GradientStop { position: 1; color: "#e9cf8f" } }
                }
                ClippingRectangle {
                    anchors { fill: parent; margins: 13 }
                    radius: 15
                    color: card.t.dark?.bg ?? "#0b090a"
                    Image {
                        readonly property real wide: 404 * 1440 / 470
                        width: 404; height: 470
                        source: card.still.url
                        sourceClipRect: Qt.rect(Math.max(0, Math.min(2560 - wide, Switch.middle(card.t.id) - wide / 2)) * card.part, 0, wide * card.part, 1440 * card.part)
                        fillMode: card.part ? Image.Stretch : Image.PreserveAspectCrop
                        asynchronous: true; cache: false; mipmap: true; retainWhileLoading: true
                    }
                    Rectangle { y: 270; width: parent.width; height: 200; gradient: Gradient { GradientStop { position: 0; color: Qt.alpha(card.t.dark?.bg ?? "#0b090a", 0) } GradientStop { position: 1; color: card.t.dark?.bg ?? "#0b090a" } } }
                    // The foil: a rainbow that lies across the drawn card.
                    Rectangle {
                        visible: card.on
                        x: -260; y: 40; width: 924; height: 330
                        rotation: -58
                        opacity: 0.18
                        gradient: Gradient { GradientStop { position: 0; color: "#00ffffff" } GradientStop { position: 0.24; color: "#ff9ad6" } GradientStop { position: 0.42; color: "#9affea" } GradientStop { position: 0.56; color: "#fff59a" } GradientStop { position: 0.74; color: "#9ab8ff" } GradientStop { position: 1; color: "#00ffffff" } }
                    }
                    Rectangle { width: digits.width + 30; height: 52; bottomRightRadius: 16; color: "#e00b090a"; Text { id: digits; anchors.centerIn: parent; text: card.modelData.saved ? "MIX" : Switch.number(card.t); color: "#f6f1ea"; font { family: "Anton"; pixelSize: 32 } } }
                    // The names further out would shine through behind the tiles and the keys.
                    Text { visible: Math.abs(card.off) < 2; x: 21; y: 462; width: 370; height: 72; verticalAlignment: Text.AlignVCenter; text: (card.modelData.saved?.name ?? card.t.name).toUpperCase(); textFormat: Text.PlainText; color: "#f6f1ea"; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 24; font { family: "Anton"; pixelSize: 58 } }
                    Text { visible: Math.abs(card.off) < 2; x: 22; y: 540; width: 364; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; text: card.modelData.saved ? Switch.made(card.modelData.saved) : card.t.line ?? ""; textFormat: Text.PlainText; color: "#e2dbd4"; font { family: "Oswald"; pixelSize: 19; weight: Font.Light } }
                }
                TapHandler { onTapped: Switch.choose(card.index); onDoubleTapped: { Switch.choose(card.index); Switch.apply(false) } }
            }
        }
        // As wide as the screen, and down to its foot where that is lower than the sheet.
        readonly property real across: root.width / scale
        Rectangle { z: 80; anchors.horizontalCenter: parent.horizontalCenter; y: 1440; width: parent.across; height: 2000; color: "#0e0b19" }
        Rectangle { z: 80; anchors.horizontalCenter: parent.horizontalCenter; y: 1130; width: parent.across; height: 310; gradient: Gradient { GradientStop { position: 0; color: "#000e0b19" } GradientStop { position: 0.3; color: "#e60e0b19" } GradientStop { position: 1; color: "#0e0b19" } } }
        MouseArea { z: 85; anchors.horizontalCenter: parent.horizontalCenter; y: 1212; width: parent.across; height: 2000 }      // a click on the tiles or between them is none on the card behind
        Strip { z: 90; anchors.horizontalCenter: parent.horizontalCenter; y: 1224; reach: 2300; tile: 118; radius: 10; family: "Oswald"; size: 21; ink: "#f6f1ea"; sub: "#cfc7dc"; accent: "#f3e4b6"; field: "#2a2444"; blank: "#100c1c" }
        Caps { z: 90; anchors.horizontalCenter: parent.horizontalCenter; y: 1396; family: "Oswald"; size: 19; ink: "#f6f1ea"; sub: "#cfc7dc"; spacing: 24 }
    }
}
