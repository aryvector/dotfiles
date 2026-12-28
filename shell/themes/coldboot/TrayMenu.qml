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
            Rectangle {
                readonly property bool rule: entry.modelData.isSeparator
                readonly property bool lit: over.containsMouse && entry.modelData.enabled && !rule
                readonly property color ink: !entry.modelData.enabled ? root.c.muted : lit ? root.c.litFg : root.c.fg
                width: parent.width
                height: rule ? 14 : 44
                color: lit ? root.c.lit : "transparent"
                Rectangle { visible: parent.rule; anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 2; color: root.c.line }
                Check { id: box; visible: !parent.rule && entry.modelData.buttonType !== QsMenuButtonType.None; c: root.c; x: 12 + 24 * root.depth; anchors.verticalCenter: parent.verticalCenter; on: entry.modelData.checkState !== Qt.Unchecked }
                Mono { visible: !parent.rule; t: root.t; x: (box.visible ? 50 : 14) + 24 * root.depth; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x - (entry.modelData.hasChildren ? 40 : 12); text: entry.modelData.text; color: parent.ink }
                Sign { visible: !parent.rule && entry.modelData.hasChildren; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } name: entry.open ? "tri" : "arr"; ink: parent.ink }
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
