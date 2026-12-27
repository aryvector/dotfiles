import QtQuick
import Quickshell

// The entries of a tray menu. A submenu opens below its entry, so that one stays under the mouse.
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
                id: line
                readonly property bool on: over.containsMouse && entry.modelData.enabled && !entry.modelData.isSeparator
                readonly property color ink: !entry.modelData.enabled ? root.c.muted : on ? root.c.onAcc : root.c.fg
                width: parent.width
                height: entry.modelData.isSeparator ? 14 : 42
                Rectangle { visible: line.on; anchors { fill: parent; leftMargin: 4; rightMargin: 4 } radius: 15; color: root.c.acc }
                Rectangle { visible: entry.modelData.isSeparator; x: 18; y: 6; width: parent.width - 36; height: 2; radius: 1; color: root.c.faint }
                Word {
                    t: root.t
                    visible: !entry.modelData.isSeparator
                    anchors { left: parent.left; leftMargin: 18 + 18 * root.depth; right: mark.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    text: entry.modelData.text
                    color: line.ink
                    font.pixelSize: 19
                }
                Sign {
                    id: mark
                    anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                    size: 20; thick: 3
                    name: entry.modelData.hasChildren ? entry.open ? "min" : "plus" : entry.modelData.buttonType !== QsMenuButtonType.None && entry.modelData.checkState !== Qt.Unchecked ? "tick" : ""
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
