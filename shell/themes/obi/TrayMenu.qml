import QtQuick
import Quickshell

// The entries of a tray menu. The menu stands on the band and grows upward, so a submenu opens above its
// entry: that one stays under the mouse.
Column {
    id: root
    required property var t
    required property var c
    required property var menu
    property int depth: 0
    signal done
    topPadding: depth ? 0 : 8
    bottomPadding: topPadding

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

            Loader { id: sub; width: parent.width; onLoaded: item.done.connect(root.done) }
            Rectangle {
                id: line
                readonly property bool on: over.containsMouse && entry.modelData.enabled && !entry.modelData.isSeparator
                readonly property color ink: !entry.modelData.enabled ? root.c.muted : on ? root.c.card : root.c.fg
                width: parent.width
                height: entry.modelData.isSeparator ? 13 : 38
                color: on ? root.c.fg : "transparent"

                Dashes { visible: entry.modelData.isSeparator; x: 20; y: 6; width: parent.width - 40; color: root.c.muted }
                Serif {
                    t: root.t
                    visible: !entry.modelData.isSeparator
                    anchors { left: parent.left; leftMargin: 20 + 20 * root.depth; right: mark.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    text: entry.modelData.text
                    color: line.ink
                    font.pixelSize: 22
                }
                Mono {
                    id: mark
                    t: root.t
                    anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
                    text: entry.modelData.hasChildren ? entry.open ? "−" : "+"
                        : entry.modelData.buttonType === QsMenuButtonType.None ? "" : entry.modelData.checkState === Qt.Unchecked ? "□" : "■"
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
        }
    }
}
