import QtQuick
import qs.services

// What a right click on the button or the title of a window offers.
Popout {
    id: root
    property var w: null
    wide: 380
    function ask(window, item) {
        const same = visible && w === window;
        visible = false;
        if (same) return;
        w = window;
        toggle(item, true);
    }
    Column {
        width: parent.width
        Repeater {
            model: root.visible ? Windows.choices(root.w) : []
            Pick { required property var modelData; t: root.t; c: root.c; menu: true; text: modelData.name; onClicked: { root.visible = false; modelData.run() } }
        }
    }
}
