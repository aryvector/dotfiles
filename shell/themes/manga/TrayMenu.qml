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
                height: entry.modelData.isSeparator ? 14 : 38
                readonly property bool lit: over.containsMouse && entry.modelData.enabled && !entry.modelData.isSeparator
                readonly property color ink: !entry.modelData.enabled ? root.s.muted : lit ? root.s.black : root.s.fg
                color: lit ? root.s.acc : "transparent"

                Row {
                    visible: entry.modelData.isSeparator
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6
                    Repeater { model: Math.max(0, Math.floor((line.width - 32) / 12)); Rectangle { width: 6; height: 2; color: root.s.muted } }
                }
                Mono {
                    visible: !entry.modelData.isSeparator
                    anchors { left: parent.left; leftMargin: 18 + 20 * root.depth; right: mark.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    s: root.s
                    color: line.ink
                    font { pixelSize: 16; bold: line.lit }
                    text: entry.modelData.text
                }
                Mono {
                    id: mark
                    anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
                    s: root.s
                    color: line.ink
                    font { pixelSize: 16; bold: true }
                    text: entry.modelData.hasChildren ? entry.open ? "−" : "+"
                        : entry.modelData.buttonType === QsMenuButtonType.None ? "" : entry.modelData.checkState === Qt.Unchecked ? "□" : "■"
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
