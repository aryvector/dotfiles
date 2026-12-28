import QtQuick
import qs.services

// What can be done with a window.
Popout {
    id: root
    property var w: null
    wide: 420
    onVisibleChanged: if (!visible) w = null
    function ask(window, item) {
        const same = visible && w === window;
        visible = false;
        if (same) return;
        w = window;
        toggle(item);
    }
    Item {
        width: parent.width; height: things.height + 56
        Column {
            id: things
            x: 40; y: 28
            width: 336
            Repeater {
                model: Windows.choices(root.w)
                Entry { required property var modelData; t: root.t; c: root.c; text: modelData.name; onClicked: { const run = modelData.run; root.visible = false; run() } }
            }
        }
    }
}
