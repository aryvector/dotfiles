import QtQuick
import qs.services

// What can be done with a window: the right click on its title.
Popout {
    id: root
    property var w: null
    function ask(window, item) {
        const same = visible && w === window;
        visible = false;
        if (same || !window) return;
        w = window;
        from = Math.max(104, item.mapToItem(null, 0, item.height).y / unit + 6);
        toggle(item);
    }
    wide: 360
    onVisibleChanged: if (!visible) w = null
    Column {
        x: 16; width: 308
        Word { t: root.t; width: parent.width; height: 38; text: root.w ? Apps.title(root.w) || Apps.of(root.w).name.toLowerCase() : ""; color: root.c.muted; font.pixelSize: 17 }
        Repeater {
            model: Windows.choices(root.w)
            Entry { required property var modelData; t: root.t; c: root.c; mark: false; text: modelData.name; onClicked: { const run = modelData.run; root.visible = false; run() } }
        }
    }
}
