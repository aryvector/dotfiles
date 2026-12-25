import QtQuick
import qs.services

// What can be done with a window, from its emblem in the bar.
Popout {
    id: root
    property var w: null
    wide: 300
    title: Apps.of(w).name
    onVisibleChanged: if (!visible) w = null
    Column {
        x: 20
        width: parent.width - 40
        topPadding: 6; bottomPadding: 14
        spacing: 6
        Repeater {
            model: Windows.choices(root.w)
            Pick { required property var modelData; t: root.t; height: 40; text: modelData.name; onClicked: { modelData.run(); root.visible = false } }
        }
    }
}
