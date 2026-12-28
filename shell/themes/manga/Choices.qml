import QtQuick
import qs.services

// What a right click on the name of a window offers.
Popout {
    id: root
    property var w: null
    below: true
    title: w ? Apps.of(w).name.toLowerCase() : ""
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
            Pick { required property var modelData; s: root.s; text: modelData.name; onClicked: { const run = modelData.run; root.visible = false; run() } }
        }
    }
}
