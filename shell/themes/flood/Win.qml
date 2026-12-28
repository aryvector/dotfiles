import QtQuick
import QtQuick.Effects
import "cut.js" as Shapes

// A window of flood: a sheet of paper with a light behind it, its name on the upper edge. In use it burns (light look: a stepped
// frame) and its eyes are open. `hollow`: only the frame, for a real window that is in it (Frames.qml). What stands in it is a
// child; `inner` is the place for it. Flames and light reach 20 pixels out of it, so leave that much room.
// The lock screen draws with this too: nothing of core/ or services/ in here or in Eyes.qml.
Item {
    id: root
    required property var t
    required property var c
    property bool active: false
    property bool hollow: false
    property string title
    property int size: 42             // of the title
    property int seed: Shapes.seedOf(title)
    property bool under: false        // the first letter is the key of this window: a line under it
    property var buttons: []          // see Eyes
    property bool eyes: true
    property bool lively: false       // the flames may grow when it comes into use
    signal menu                       // a click on the title
    signal held(var event)            // the title was pressed with the right button
    default property alias content: inside.data
    property alias inner: inside
    readonly property alias tab: tab      // the name, what takes the mouse on it, and the eyes: Frames.qml lays them in a Reach
    readonly property alias grip: grip
    readonly property alias look: look
    readonly property int rim: 8      // the paper around what is in it
    property int head: 60             // and above it, with the title: more for a large one, 12 without any
    readonly property real named: tab.visible ? tab.x + tab.width : 0      // how far the name reaches
    readonly property int free: width - 40 - (eyes ? look.width + 16 : 0)
    property real rise: active ? 1 : 0
    Behavior on rise { enabled: root.lively; NumberAnimation { duration: 220; easing.type: Easing.OutBack } }

    Item {
        id: paper
        x: 3; y: root.head - root.rim + 3
        width: root.width - 6; height: root.height - y - 3
        RectangularShadow {
            anchors.fill: parent
            color: root.active ? root.c.halo : root.c.haloOff
            blur: root.active ? 46 : 24
            spread: root.active ? 8 : 2
            opacity: root.active ? 0.85 : 0.6
        }
        Loader {
            anchors.fill: parent
            active: root.rise > 0
            sourceComponent: root.c.steps ? stepped : burning
            Component { id: burning; Flames { c: root.c; seed: root.seed; rise: root.rise; high: Math.max(60, root.head) } }
            Component { id: stepped; Steps { c: root.c; rise: root.rise } }
        }
        Sheet { anchors.fill: parent; keep: true; off: 2; seed: root.seed + 1; fill: root.c.bg; ink: root.active ? root.c.rim : root.c.rimOff; thick: root.active ? 5 : 4 }
        Grain { visible: !root.hollow; anchors { fill: parent; margins: 3 } much: root.c.steps ? 0.16 : 0.3 }
    }

    // The name, on a piece of light that stands on the edge.
    Item {
        id: tab
        visible: root.title !== "" && root.free > 60
        x: 10; y: 0
        width: name.width + 40; height: root.head - root.rim + 6
        Cut { anchors.fill: parent; fill: root.active ? root.c.tab : root.c.tabOff; ink: root.c.ink; thick: root.c.steps ? 4 : 0; path: `M0 ${tab.height}L7 3L${tab.width - 14} 6L${tab.width} ${tab.height}Z` }
        Title { id: name; t: root.t; x: 18; y: Math.round((tab.height - height) / 2) + 1; text: root.title; size: root.size; ink: root.c.onTab; most: root.free - 40 }
        Rectangle { visible: root.under; x: 18; y: tab.height - 7; width: 24; height: 4; color: root.c.onTab }
        Item { id: grip; anchors.fill: parent; MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? root.held(event) : root.menu() } }
    }
    Eyes { id: look; visible: root.eyes && root.width > 170; anchors { right: parent.right; rightMargin: 24 } y: root.head - 60; scale: Math.max(1, root.head / 66); transformOrigin: Item.BottomRight; c: root.c; on: root.active; buttons: root.buttons; seed: root.seed % 50 }

    Item { id: inside; x: root.rim; y: root.head; width: root.width - 2 * root.rim; height: root.height - root.head - root.rim; clip: true }
}
