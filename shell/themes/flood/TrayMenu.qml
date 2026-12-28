import QtQuick
import Quickshell

// The entries of a tray menu. A submenu opens in place, under its entry.
Column {
    id: root
    required property var t
    required property var c
    required property var menu
    property int depth: 0
    signal done

    QsMenuOpener { id: opener; menu: root.menu }

    Repeater {
        model: opener.children
        Column {
            id: entry
            required property var modelData
            property bool open: false
            width: root.width
            // By name: a component cannot contain itself.
            function flip() {
                open = !open;
                if (open) sub.setSource("TrayMenu.qml", { t: root.t, c: root.c, menu: modelData, depth: root.depth + 1 }); else sub.source = "";
            }
            Item {
                id: row
                readonly property bool rule: entry.modelData.isSeparator
                readonly property bool lit: over.containsMouse && entry.modelData.enabled && !rule
                readonly property color ink: !entry.modelData.enabled ? root.c.muted : lit ? root.c.litFg : root.c.fg
                width: parent.width
                height: rule ? 16 : 50
                Sheet { visible: row.lit; anchors.fill: parent; fill: root.c.lit; seed: 8 }
                Sheet { visible: row.rule; anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 4; off: 0.8; seed: 2; fill: root.c.line }
                Check { id: box; visible: !row.rule && entry.modelData.buttonType !== QsMenuButtonType.None; c: root.c; ink: row.ink; x: 10 + 24 * root.depth; anchors.verticalCenter: parent.verticalCenter; on: entry.modelData.checkState !== Qt.Unchecked }
                Say { visible: !row.rule; t: root.t; x: (box.visible ? 56 : 16) + 24 * root.depth; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x - (entry.modelData.hasChildren ? 46 : 14); text: entry.modelData.text; color: row.ink; opacity: entry.modelData.enabled ? 1 : 0.7 }
                Sign { visible: !row.rule && entry.modelData.hasChildren; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } name: entry.open ? "down" : "right"; thick: 3; ink: row.ink }
                MouseArea {
                    id: over
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        if (!entry.modelData.enabled || entry.modelData.isSeparator) return;
                        if (entry.modelData.hasChildren) return entry.flip();
                        entry.modelData.triggered();
                        root.done();
                    }
                }
            }
            Loader { id: sub; width: parent.width; onLoaded: item.done.connect(root.done) }
        }
    }
}
