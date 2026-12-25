import QtQuick
import qs.services

// What a right click on a node of the wire offers for its window.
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
        x: 10; y: 8
        width: parent.width - 20
        spacing: 4
        bottomPadding: 10
        Mono { t: root.t; width: parent.width; height: 26; text: "// " + Apps.of(root.w).name.toLowerCase(); color: root.c.muted; font { pixelSize: 14; letterSpacing: 1.1 } }
        Repeater {
            model: root.visible ? Windows.choices(root.w) : []
            Pick { required property var modelData; t: root.t; c: root.c; height: 36; text: modelData.name; onClicked: { root.visible = false; modelData.run() } }
        }
    }
}
