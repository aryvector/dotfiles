import QtQuick
import qs.core
import qs.services

// Line-up: every theme is a slanted strip with its face, the chosen one stands wide open.
Item {
    id: root
    readonly property var t: Switch.t
    readonly property color accent: t.dark?.accText ?? t.dark?.acc ?? "#fbf7f0"
    readonly property int count: Switch.entries.length
    readonly property real lean: 170 / 980
    readonly property real open: 1278
    readonly property real thin: Math.max(24, Math.min(300, (2488 - open) / Math.max(1, count - 1) - 10))
    readonly property bool move: Themes.now.motion !== "none" && !Busy.on

    Item {
        width: 2560; height: 1440
        anchors.horizontalCenter: parent.horizontalCenter
        scale: Math.min(1, root.width / width)

        Text { x: 70; y: 24; text: "PICK A THEME"; color: "#fbf7f0"; font { family: "Anton"; pixelSize: 54 } }
        Text { x: 410; y: 52; textFormat: Text.PlainText; text: Switch.note || `${Switch.sel + 1} of ${root.count}`; color: Switch.note ? root.accent : "#b9b2ac"; font { family: "Oswald"; pixelSize: 28 } }

        Repeater {
            model: Switch.entries
            Item {
                id: strip
                required property var modelData
                required property int index
                readonly property var t: modelData.t
                readonly property bool on: index === Switch.sel
                readonly property var still: Switch.still(t.id)
                readonly property real part: still.wide / 2560
                x: -8 + index * (root.thin + 10) + (index > Switch.sel ? root.open - root.thin : 0) - (on ? root.lean * 54 : 0)
                y: on ? 96 : 150
                width: on ? root.open : root.thin; height: on ? 1088 : 980
                Behavior on x { enabled: root.move; NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
                Behavior on width { enabled: root.move; NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
                z: on ? 1 : 0
                clip: true
                transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -root.lean, 0, root.lean * strip.height, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                Rectangle { anchors.fill: parent; color: strip.t.dark?.bg ?? "#151515" }
                // In here everything stands upright again.
                Item {
                    width: strip.width + root.lean * strip.height; height: strip.height
                    transform: Matrix4x4 { matrix: Qt.matrix4x4(1, root.lean, 0, -root.lean * strip.height, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                    Image {
                        // Only the part with the face is kept in memory.
                        readonly property real wide: (root.thin + 170) * 2560 / 2178
                        width: root.thin + 170; height: 980
                        visible: !strip.on || large.status !== Image.Ready
                        opacity: over.hovered ? 1 : 0.66
                        source: strip.still.url
                        sourceClipRect: Qt.rect(Math.max(0, Math.min(2560 - wide, Switch.middle(strip.t.id) - wide / 2)) * strip.part, 121 * strip.part, wide * strip.part, 1152 * strip.part)
                        fillMode: strip.part ? Image.Stretch : Image.PreserveAspectCrop
                        asynchronous: true; cache: false; mipmap: true
                    }
                    Image { id: large; x: -Math.max(0, Math.min(width - parent.width, Switch.middle(strip.t.id) * height / 1440 - parent.width / 2)); width: height * 16 / 9; height: 1088; source: strip.on ? strip.still.url : ""; sourceSize.height: 1440; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false; retainWhileLoading: true }
                }
                Text {
                    visible: !strip.on
                    x: (root.thin - height) / 2; y: 956
                    transformOrigin: Item.TopLeft
                    rotation: -90
                    text: (strip.modelData.saved?.name ?? strip.t.name).toUpperCase()
                    textFormat: Text.PlainText
                    color: "#fbf7f0"
                    style: Text.Outline; styleColor: "#070607"
                    font { family: "Anton"; pixelSize: Math.min(38, root.thin * 0.5) }
                }
                // Smooth edges: the clip itself has none.
                Rectangle { visible: !strip.on; x: -2; width: 4; height: parent.height; color: "#070607"; antialiasing: true }
                Rectangle { visible: !strip.on; x: parent.width - 2; width: 4; height: parent.height; color: "#070607"; antialiasing: true }
                Rectangle { visible: strip.on; anchors.fill: parent; color: "transparent"; antialiasing: true; border { width: 7; color: root.accent } }
                HoverHandler { id: over }
                TapHandler { onTapped: Switch.choose(strip.index); onDoubleTapped: { Switch.choose(strip.index); Switch.apply(false) } }
            }
        }

        Text { x: 70; y: 1190; width: 530; height: 176; verticalAlignment: Text.AlignVCenter; text: (Switch.entry.saved?.name ?? root.t.name).toUpperCase(); textFormat: Text.PlainText; color: root.accent; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 40; font { family: "Anton"; pixelSize: 150 } }
        Text { x: 74; y: 1356; width: 520; elide: Text.ElideRight; text: Switch.entry.saved ? Switch.made(Switch.entry.saved) : root.t.line ?? ""; textFormat: Text.PlainText; color: "#d9d2cb"; font { family: "Oswald"; pixelSize: 25 } }
        Strip { x: 640; y: 1212; reach: 1850; tile: 122; family: "Oswald"; size: 23; ink: "#fbf7f0"; sub: "#b9b2ac"; accent: root.accent; field: "#1c191a"; blank: "#0b090a" }
        Caps { anchors { right: parent.right; rightMargin: 70 } y: 1396; family: "Oswald"; size: 19; ink: "#fbf7f0"; sub: "#b9b2ac"; spacing: 24 }
    }
}
