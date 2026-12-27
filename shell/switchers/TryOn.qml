import QtQuick
import qs.core

// Try it on: the whole screen is the theme you look at. Everything to choose lies on one tray at the foot.
Item {
    id: root
    readonly property var t: Switch.t
    readonly property color accent: t.dark?.accText ?? t.dark?.acc ?? "#ffffff"
    readonly property int count: Switch.entries.length
    readonly property int side: Math.min(5, Math.floor(count / 2))      // so many on each side of the chosen one: a sixth leaves the sheet

    Rectangle { anchors.fill: parent; color: root.t.dark?.bg ?? "#0b090a" }
    Image {
        // On a narrow screen the part with the face.
        width: Math.max(root.width, 2560); height: width * 9 / 16
        x: -Math.max(0, Math.min(width - root.width, Switch.middle(root.t.id) * width / 2560 - root.width / 2)); y: (1440 - height) / 2
        source: Switch.still(root.t.id).url; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false; retainWhileLoading: true
    }
    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 620; gradient: Gradient { GradientStop { position: 0; color: "#00000000" } GradientStop { position: 0.55; color: "#c8000000" } GradientStop { position: 1; color: "#f0000000" } } }

    Item {
        width: 2560; height: 1440
        anchors.horizontalCenter: parent.horizontalCenter
        scale: Math.min(1, root.width / width); transformOrigin: Item.Bottom

        Rectangle { x: 60; y: 900; width: 2440; height: 224; radius: 22; color: "#ea0b090a"; border { width: 1; color: "#30ffffff" } }
        Text { x: 108; y: 916; width: 540; height: 110; verticalAlignment: Text.AlignVCenter; text: Switch.entry.saved?.name ?? root.t.name; textFormat: Text.PlainText; color: "#ffffff"; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 36; font { family: "Caprasimo"; pixelSize: 88 } }
        Text { x: 112; y: 1034; width: 540; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; textFormat: Text.PlainText; text: Switch.note || (Switch.entry.saved ? Switch.made(Switch.entry.saved) : root.t.line ?? ""); color: Switch.note ? root.accent : "#e8e2dc"; font { family: "Oswald"; pixelSize: 25; weight: Font.Light } }
        Strip { x: 690; y: 930; reach: 1770; tile: 130; radius: 10; family: "Oswald"; size: 21; ink: "#ffffff"; sub: "#d5cfc9"; accent: root.accent; field: "#2a2628"; blank: "#0b090a" }

        Repeater {
            model: 2 * root.side + 1
            Item {
                id: other
                required property int index
                readonly property int off: index - root.side
                readonly property int i: (Switch.sel + off + root.count) % root.count
                readonly property var entry: Switch.entries[i]
                readonly property bool on: !off
                width: on ? 344 : 196 - Math.abs(off) * 7; height: Math.round(width * 9 / 16)
                x: 1280 + off * 204 + Math.sign(off) * 78 - width / 2; y: 1258 - height / 2 - (on ? 6 : 0)
                opacity: 1 - Math.abs(off) * 0.09
                Image { anchors.fill: parent; source: other.entry ? Switch.still(other.entry.t.id).url : ""; sourceSize.width: 700; fillMode: Image.PreserveAspectCrop; asynchronous: true; retainWhileLoading: true }
                Rectangle { anchors { fill: parent; margins: -5 } visible: other.on; radius: 4; color: "transparent"; border { width: 5; color: root.accent } }
                Text { visible: !other.on; anchors { top: parent.bottom; topMargin: 6; horizontalCenter: parent.horizontalCenter } text: other.entry?.saved?.name ?? other.entry?.t.name ?? ""; textFormat: Text.PlainText; color: "#f2ede8"; font { family: "Oswald"; pixelSize: 20 } }
                TapHandler { onTapped: Switch.choose(other.i); onDoubleTapped: Switch.apply(false) }
            }
        }
        Caps { anchors.horizontalCenter: parent.horizontalCenter; y: 1396; family: "Oswald"; size: 19; ink: "#ffffff"; sub: "#d5cfc9"; spacing: 24 }
    }
}
