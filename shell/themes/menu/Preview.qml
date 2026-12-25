import QtQuick
import qs.services

// The window in front, live, under its name in the bar.
Popout {
    id: root
    property var w: null
    readonly property var app: Apps.of(w)
    readonly property var at: w?.lastIpcObject ?? {}
    wide: 700
    title: "in front"
    onWChanged: if (!w) visible = false
    Item {
        width: parent.width
        height: 66 + stage.height
        Rectangle {
            id: stage
            readonly property size source: view.hasContent ? view.sourceSize : Qt.size(16, 9)
            x: 24; y: 4
            width: parent.width - 48
            height: Math.min(560, width * source.height / Math.max(1, source.width))
            color: root.c.card
            WindowView {
                id: view
                w: root.w
                capture: root.visible
                every: 33
                anchors.centerIn: parent
                constraintSize: Qt.size(stage.width, stage.height)
            }
            Emblem { visible: !view.hasContent; t: root.t; w: root.w; anchors.centerIn: parent; width: 120; height: 120 }
        }
        Slant {
            id: name
            x: 24; anchors { bottom: parent.bottom; bottomMargin: 8 }
            width: Math.min(big.implicitWidth, 260); height: 40
            Display { id: big; t: root.t; width: parent.width; elide: Text.ElideRight; text: root.app.name; color: root.c.fg; font.pixelSize: 40 }
        }
        Mono { t: root.t; anchors { left: name.right; leftMargin: 18; right: parent.right; rightMargin: 24; bottom: parent.bottom; bottomMargin: 14 } elide: Text.ElideRight; color: root.c.muted
            text: [root.w?.title ?? "", (root.at.size ?? []).join(" × "), root.at.floating ? "floats" : "tiled"].filter(s => s).join(" · ") }
    }
}
