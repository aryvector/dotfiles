import QtQuick
import qs.services

// What can be done with a window: a right click on it in the bar, or on its name above it.
Popout {
    id: root
    property var w: null
    title: "// " + (w ? Apps.of(w).name.toLowerCase() : "")
    onVisibleChanged: if (!visible) w = null
    function ask(window, item) {
        const same = visible && w === window;
        visible = false;
        if (same || !window) return;
        w = window;
        toggle(item);
    }
    Column {
        width: parent.width
        Repeater {
            model: Windows.choices(root.w)
            Rectangle {
                id: choice
                required property var modelData
                width: parent.width; height: 36
                color: over.containsMouse ? root.k.c.acc : "transparent"
                Mono { k: root.k; x: 10; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 20; text: choice.modelData.name; color: over.containsMouse ? root.k.c.onAcc : root.k.c.fg }
                MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: { const run = choice.modelData.run; root.visible = false; run() } }
            }
        }
    }
}
