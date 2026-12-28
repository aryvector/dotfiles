import QtQuick
import qs.services

// What can be done with a window: the right button on it in the bar, or on its caption above it.
Popout {
    id: root
    property var w: null
    wide: 340
    name: w ? Apps.of(w).name : ""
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
            Pick { required property var modelData; t: Object.assign({}, root.t, { dark: root.c }); text: modelData.name; onClicked: { const run = modelData.run; root.visible = false; run() } }
        }
    }
}
