import QtQuick
import qs.services
import "words.js" as Words

// What can be done with a window: the right button on its icon in the taskbar, or on its name above it.
Popout {
    id: root
    property var w: null
    wide: 400
    crumbs: w ? Words.crumbs(Apps.of(w), Apps.title(w)) : []
    onVisibleChanged: if (!visible) w = null
    onWChanged: if (!w) visible = false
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
                width: parent.width; height: 42
                color: pick.containsMouse ? Qt.alpha(root.s.acc, 0.12) : "transparent"
                Mono { x: 18; height: 41; verticalAlignment: Text.AlignVCenter; s: root.s; color: pick.containsMouse ? root.s.accText : root.s.fg; text: choice.modelData.name }
                Dash { anchors.bottom: parent.bottom; width: parent.width; ink: root.s.line }
                MouseArea { id: pick; anchors.fill: parent; hoverEnabled: true; onClicked: { const run = choice.modelData.run; root.visible = false; run() } }
            }
        }
    }
}
