import QtQuick
import Quickshell

// The entries of a tray menu. A submenu opens in place, under its entry.
Column {
    id: root
    required property var s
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
                if (open) sub.setSource("TrayMenu.qml", { s: root.s, menu: modelData, depth: root.depth + 1 }); else sub.source = "";
            }

            Rectangle {
                id: line
                width: parent.width
                height: entry.modelData.isSeparator ? 13 : 38
                readonly property bool lit: over.containsMouse && entry.modelData.enabled && !entry.modelData.isSeparator
                readonly property color ink: !entry.modelData.enabled ? root.s.muted : lit ? root.s.accText : root.s.fg
                color: lit ? Qt.alpha(root.s.acc, 0.08) : "transparent"

                Dash { visible: entry.modelData.isSeparator; x: 16; y: 6; width: parent.width - 32; ink: root.s.muted }
                Mono {
                    visible: !entry.modelData.isSeparator
                    anchors { left: parent.left; leftMargin: 16 + 20 * root.depth; right: mark.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    s: root.s
                    color: line.ink
                    text: entry.modelData.text
                }
                Mono {
                    id: mark
                    anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                    s: root.s
                    color: line.lit ? root.s.accText : root.s.muted
                    text: entry.modelData.hasChildren ? entry.open ? "▾" : "▸"
                        : entry.modelData.buttonType === QsMenuButtonType.None ? "" : entry.modelData.checkState === Qt.Unchecked ? "[ ]" : "[x]"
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
