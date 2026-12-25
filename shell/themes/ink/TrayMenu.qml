import QtQuick
import Quickshell

// The entries of a tray menu. A submenu opens in place, under its entry.
Column {
    id: root
    required property var k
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
                if (open) sub.setSource("TrayMenu.qml", { k: root.k, menu: modelData, depth: root.depth + 1 }); else sub.source = "";
            }

            Rectangle {
                id: line
                readonly property bool on: over.containsMouse && entry.modelData.enabled && !entry.modelData.isSeparator
                readonly property color ink: !entry.modelData.enabled ? root.k.c.muted : on ? root.k.c.bg : root.k.c.fg
                width: parent.width
                height: entry.modelData.isSeparator ? 13 : 32
                color: on ? root.k.c.fg : "transparent"

                Rectangle { visible: entry.modelData.isSeparator; anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 1; color: root.k.c.fg }
                Mono {
                    k: root.k
                    visible: !entry.modelData.isSeparator
                    anchors { left: parent.left; leftMargin: 10 + 20 * root.depth; right: mark.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    text: entry.modelData.text
                    color: line.ink
                }
                Mono {
                    id: mark
                    k: root.k
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    text: entry.modelData.hasChildren ? entry.open ? "−" : "+"
                        : entry.modelData.buttonType === QsMenuButtonType.None ? "" : entry.modelData.checkState === Qt.Unchecked ? "[ ]" : "[x]"
                    color: line.ink
                }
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
