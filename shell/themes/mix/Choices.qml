import QtQuick
import qs.services

// What a right click on the icon of a window offers.
Popout {
    id: root
    property var w: null
    wide: 300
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
        Mono { t: root.t; width: parent.width; height: 30; text: "// " + Apps.of(root.w).name.toLowerCase(); color: root.c.muted; font { pixelSize: 15; letterSpacing: 1.2 } }
        Repeater {
            model: root.visible ? Windows.choices(root.w) : []
            Pick { required property var modelData; t: root.t; c: root.c; height: 38; text: modelData.name; onClicked: { root.visible = false; modelData.run() } }
        }
    }
}
