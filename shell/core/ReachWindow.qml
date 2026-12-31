import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// One for each screen: it takes the mouse for every Reach on it, but not where a floating window lies over that. hypr/floats.lua
// says where these are, and where the pointer is after a click. A menu of a program keeps every movement to itself, but a press would
// come here: when the pointer is on one of these places and nothing here feels it, there is a menu, and it gets the press. For a menu
// that does not do so floats.lua says "aryshell menu" after a right click.
PanelWindow {
    id: root
    required property var modelData
    readonly property var mine: Reaches.items.filter(item => item.screen === modelData.name && item.visible)
    property var floats: []       // [x, y, w, h]
    property bool menu: false
    property real since: 0        // when it was last over
    screen: modelData
    visible: mine.length > 0
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "aryshell-reach"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    color: "transparent"
    mask: Region { regions: root.menu ? [] : [...hands.instances, ...lids.instances] }
    Variants { id: hands; model: root.mine; Region { required property var modelData; item: modelData.inside } }
    Variants { id: lids; model: root.floats; Region { required property var modelData; x: modelData[0]; y: modelData[1]; width: modelData[2]; height: modelData[3]; intersection: Intersection.Subtract } }
    Item { id: place; anchors.fill: parent }
    Component.onCompleted: Reaches.hold(modelData.name, place)
    Component.onDestruction: Reaches.hold(modelData.name, null)
    Timer {
        id: felt
        property point at
        interval: 40      // the movement itself may come later than the word of it
        onTriggered: root.menu = root.mine.some(r => at.x >= r.spot.x && at.x < r.spot.right && at.y >= r.spot.y && at.y < r.spot.bottom) && !root.mine.some(r => r.hovered)
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "custom") return;
            if (event.data === "aryshell between") { felt.stop(); root.menu = false; root.since = Date.now(); return; }
            if (event.data === "aryshell menu") { felt.stop(); root.menu = true; return; }
            if (event.data.startsWith("aryshell between ")) {
                const [x, y] = event.data.split(" ").slice(2).map(Number);
                felt.at = Qt.point(x - root.modelData.x, y - root.modelData.y);
                // The moment after it ended: the pointer may not have moved since these places take the mouse again.
                if (Date.now() - root.since > 80) felt.start();
                return;
            }
            if (!event.data.startsWith("aryshell floats ")) return;
            const [, , name, list = ""] = event.data.split(" ");
            if (name === root.modelData.name) root.floats = list.split(";").filter(f => f).map(f => f.split(",").map((n, i) => i > 1 ? +n : n - (i ? root.modelData.y : root.modelData.x)));
        }
    }
}
