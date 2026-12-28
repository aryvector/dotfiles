import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import qs.core
import "cut.js" as Shapes

// A window of inari: a piece of a sheet that was cut, its name on a blade over the upper edge. In use the name is her hair, with
// her ears, and light runs along the edge. `hollow`: only the frame, for a real window that is in it (Frames.qml). What stands in
// it is a child; `inner` is the place for it. The light reaches 14 pixels out of it, so leave that much room.
Item {
    id: root
    required property var t
    required property var c
    property bool active: false
    property bool hollow: false
    property string title
    property int size: 27             // of the title
    property var w: null              // a real window, for the sign of its program
    property string sign              // or a sign of ours
    property bool under: false        // the first letter is the key of this window: a line under it
    property var buttons: []          // see Buttons
    property int end: buttons.length ? 44 * buttons.length + 16 : 0      // the room for what stands at the right
    property bool lively: false       // the light may come when it comes into use
    signal menu                       // a click on the title
    signal held(var event)            // the title was pressed with the right button
    default property alias content: inside.data
    property alias inner: inside
    readonly property int rim: 4      // the edge around what is in it
    readonly property int head: 52    // and above it, with the title and the ears
    readonly property int off: 22     // the corners
    readonly property int upper: head - rim
    readonly property real named: tab.visible ? tab.x + tab.width : 0      // how far the name reaches
    readonly property int free: width - 40 - end
    property real rise: active ? 1 : 0
    Behavior on rise { enabled: root.lively; NumberAnimation { duration: 220; easing.type: Easing.OutQuad } }

    RectangularShadow { visible: root.rise > 0; y: root.upper; width: root.width; height: root.height - y; color: root.c.halo; blur: 18; spread: 2; opacity: 0.75 * root.rise }
    // The strip the name stands on.
    Cut { path: `M1 ${root.upper}V${root.upper - 31}H${root.width - 13}L${root.width - 1} ${root.upper - 19}V${root.upper}Z`; fill: root.c.strip }
    // The sheet. A real window has all four corners cut: behind the two that should be whole there is ground.
    Cut {
        path: Shapes.piece(0, root.upper, root.width, root.height, root.off + 2) + (root.hollow ? Shapes.eight(root.rim, root.head, root.width - root.rim, root.height - root.rim, root.off) : "")
        fill: root.c.bg
    }
    Cut {
        path: Shapes.piece(0, root.upper, root.width, root.height, root.off + 2) + Shapes.piece(0, root.upper, root.width, root.height, root.off + 2, root.active ? 3 : 1.6)
        fill: root.c.rimOff
        shade: root.active ? trail : null
        LinearGradient {
            id: trail
            x1: root.width; y1: root.upper; x2: 0; y2: root.height
            GradientStop { position: 0; color: root.c.trail }
            GradientStop { position: 0.14; color: "#ff5a50" }
            GradientStop { position: 0.5; color: "#d8182a" }
            GradientStop { position: 1; color: root.c.trailEnd }
        }
    }
    // The two corners that were cut off.
    Cut { path: Shapes.corner(root.width, root.upper, root.off + 6); fill: root.active ? root.c.trail : root.c.rimOff }
    Cut { path: Shapes.lower(0, root.height, root.off + 6); fill: root.active ? root.c.red : root.c.rimOff }

    // The name.
    Item {
        id: tab
        visible: root.title !== "" && root.free > 60
        readonly property int from: root.active ? 82 : 24      // of the sign
        y: 0; x: 0
        width: Math.min(from + 34 + name.width + 86, root.free + 40); height: root.upper + 1
        Cut { visible: root.active; path: `M34 ${root.upper + 3}V${root.upper - 26}H${tab.width - 72}L${tab.width + 12} ${root.upper + 3}Z`; fill: root.c.red }
        Cut {
            path: root.active ? `M34 ${root.upper - 1}V${root.upper - 31}H${tab.width - 72}L${tab.width} ${root.upper - 1}Z` : `M1 ${root.upper - 1}L12 ${root.upper - 30}H${tab.width - 66}L${tab.width} ${root.upper - 1}Z`
            fill: root.active ? root.c.tab : root.c.tabOff
            ink: root.c.rimOff; thick: root.active ? 0 : 1.4
        }
        Image { visible: root.active; x: 0; y: root.upper - 50; width: 83.5; height: 51; source: root.visible && root.active ? Themes.pictures + "inari/pieces/ears.png" : ""; sourceSize.width: 168; asynchronous: true }
        Loader { x: tab.from; y: root.upper - 27; width: 22; height: 22; sourceComponent: root.sign ? ours : root.w ? theirs : null
            Component { id: ours; Sign { size: 22; name: root.sign; ink: root.active ? root.c.onTab : root.c.muted; hole: root.active ? root.c.tab : root.c.tabOff } }
            Component { id: theirs; AppSign { size: 22; t: root.t; w: root.w; ink: root.active ? root.c.onTab : root.c.muted } }
        }
        Title { id: name; t: root.t; x: tab.from + (root.sign || root.w ? 32 : 4); y: Math.round(root.upper - 16 - height / 2); text: root.title; size: root.size; ink: root.active ? root.c.onTab : root.c.onTabOff; most: root.free - 100 - tab.from }
        Rectangle { visible: root.under; x: name.x; y: root.upper - 5; width: 16; height: 3; color: root.active ? root.c.onTab : root.c.onTabOff }
        Reach {
            above: root.hollow
            anchors { fill: parent; topMargin: root.upper - 31 }
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton ? root.held(event) : root.menu() }
        }
    }
    Buttons { visible: root.buttons.length > 0 && root.width > 170; anchors { right: parent.right; rightMargin: 20 } y: root.upper - 31; c: root.c; on: root.active; buttons: root.buttons }

    Item { id: inside; x: root.rim; y: root.head; width: root.width - 2 * root.rim; height: root.height - root.head - root.rim; clip: true }
}
