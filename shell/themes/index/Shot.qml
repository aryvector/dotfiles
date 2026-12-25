import QtQuick
import qs.core
import qs.services
import "words.js" as Words

// A window with its hop letter: large over the window or on the stage, small on the shelf. The picture is the size of this item.
Item {
    id: root
    required property var s
    required property var w
    property string letter
    property bool on: false
    property bool small: false
    property bool capture: false
    property bool here: false        // it is the window in front
    readonly property bool floating: w?.lastIpcObject.floating ?? false
    readonly property int edge: on ? 3 : floating && !small ? 2 : 1
    property Item over: null         // the letters over the windows themselves: this only frames the window, and its letter lies on that item
    property var spot: null          // where it lies then, from Pages.stand
    readonly property real tag: over ? spot?.tag ?? 0 : small ? 46 : Math.min(168, 0.34 * Math.min(width, height))
    readonly property real shape: { const [a = 16, b = 9] = w?.lastIpcObject.size ?? []; return a / b }
    property Item sheet: null        // with it the window can be dragged over this sheet
    property bool carried: false
    property point hand              // where the pointer is on the sheet then
    property point home              // where this stands on it
    signal pulled(point at)
    signal dropped
    signal lost
    signal pressed
    signal moved(var area, var event)

    // In the hand it is small and hangs above the pointer, so that the workspace under it can be read.
    z: carried ? 1 : 0
    scale: carried ? Math.min(1, 240 / width) : 1
    transformOrigin: Item.TopLeft
    Behavior on scale { enabled: Look.motion !== "none"; NumberAnimation { duration: 90 } }
    transform: Translate { x: root.carried ? root.hand.x + 18 - root.home.x : 0; y: root.carried ? root.hand.y - 18 - root.height * root.scale - root.home.y : 0 }

    // Over the window itself there is no picture until it is taken along.
    Rectangle { anchors { fill: parent; margins: -root.edge } color: root.over && !root.carried ? "transparent" : root.s.card; border { width: root.edge; color: root.on ? root.s.acc : root.floating && !root.small ? root.s.fg : root.small ? root.s.line : root.s.muted } }
    Tile { visible: !view.hasContent && (!root.over || root.carried); anchors.centerIn: parent; width: 0.4 * Math.min(parent.width, parent.height); height: width; s: root.s; bare: true; w: root.w }
    View { id: view; anchors.centerIn: parent; width: Math.min(parent.width, parent.height * root.shape); height: width / root.shape; w: root.w; capture: root.capture && (!root.over || root.carried); quick: root.on }
    Grip { anchors.fill: parent }

    // Above all windows, so that the letter of a covered one can be seen too.
    Item {
        parent: root.over ? root.over : root
        readonly property bool away: !!root.over && root.carried
        x: away ? root.hand.x + 18 : root.over ? root.spot?.tx ?? 0 : root.small ? -1 : Math.min(24, root.width * 0.06)
        y: away ? root.hand.y - 18 - root.height * root.scale : root.over ? root.spot?.ty ?? 0 : root.small ? -1 : Math.min(24, root.height * 0.06)
        width: root.tag; height: root.tag
        scale: away ? 0.4 : 1
        transformOrigin: Item.TopLeft
        Rectangle {
            visible: root.letter
            anchors.fill: parent
            color: root.s.tile
            border { width: root.small ? 1 : 2; color: root.on ? root.s.lamp : root.s.paper }
            Text { anchors { centerIn: parent; verticalCenterOffset: -root.tag * 0.04 } color: root.s.lamp; font { family: root.s.mono; bold: true; pixelSize: root.tag * (root.small ? 0.58 : 0.66) } text: root.letter }
        }
        Rectangle {
            visible: !root.small && !root.carried
            y: root.letter ? root.tag + 8 : 0
            width: Math.min(name.implicitWidth + 22, root.over ? root.spot?.room ?? 0 : root.width - 2 * parent.x); height: 30
            color: root.s.tile
            border { width: 1; color: root.on ? root.s.lamp : "#8a8a8a" }
            Mono { id: name; x: 11; width: parent.width - 22; height: parent.height; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.s.paper; font.pixelSize: 16; text: [Apps.of(root.w).name.toLowerCase(), Words.crumbs(Apps.of(root.w), root.w?.title).slice(1).pop()].filter(part => part).join(" · ") }
        }
        // On the shelf the name stands at the foot of the picture.
        Rectangle {
            visible: root.small && !root.carried
            y: root.height - height + 1
            width: root.width + 2; height: 26
            color: root.s.tile
            Mono { x: 8; width: parent.width - 16; height: 25; verticalAlignment: Text.AlignVCenter; s: root.s; color: root.on ? root.s.lamp : root.s.paper; font.pixelSize: 15; text: name.text }
        }
        Loader { active: !!root.over; anchors { fill: parent; bottomMargin: -38 } sourceComponent: Grip {} }
    }
    component Grip: MouseArea {
        hoverEnabled: true
        onEntered: root.moved(this, Qt.point(mouseX, mouseY))
        property point from
        property bool pulling: false     // this press became a drag, so it is no click
        onPressed: event => { pulling = false; if (!root.sheet) return; from = mapToItem(root.sheet, event.x, event.y); root.home = root.mapToItem(root.sheet, 0, 0) }
        onPositionChanged: event => {
            if (!pressed || !root.sheet) return root.moved(this, event);
            const at = mapToItem(root.sheet, event.x, event.y);
            pulling = pulling || Math.hypot(at.x - from.x, at.y - from.y) > 12;
            if (pulling) root.pulled(at);
        }
        onReleased: if (pulling) root.dropped()
        onCanceled: root.lost()
        onClicked: if (!pulling) root.pressed()
    }
}
