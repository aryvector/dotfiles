import QtQuick
import qs.services

// What a right click on the icon of a window offers.
Popout {
    id: root
    property var w: null
    wide: 340
    function ask(window, item) {
        const same = visible && w === window;
        visible = false;
        if (same) return;
        w = window;
        toggle(item);
    }
    Column {
        x: 10; y: 10
        width: parent.width - 20
        bottomPadding: 10
        Hand { size: 14; x: 6; width: parent.width; height: 38; text: Apps.of(root.w).name; color: root.c.fg }
        Repeater {
            model: root.visible ? Windows.choices(root.w) : []
            Pick { required property var modelData; t: root.t; c: root.c; height: 42; text: modelData.name; onClicked: { root.visible = false; modelData.run() } }
        }
    }
}
