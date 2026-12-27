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

            Item {
                id: line
                width: parent.width
                height: entry.modelData.isSeparator ? 13 : 38
                readonly property bool lit: over.containsMouse && entry.modelData.enabled && !entry.modelData.isSeparator
                readonly property color ink: !entry.modelData.enabled ? root.s.muted : lit ? root.s.onRed : root.s.fg
                Lean { visible: line.lit; anchors.fill: parent; fill: root.s.acc }
                Rectangle { visible: entry.modelData.isSeparator; x: 16; y: 6; width: parent.width - 32; height: 2; color: root.s.hair }
                Mono {
                    visible: !entry.modelData.isSeparator
                    x: 24 + 20 * root.depth
                    width: parent.width - x - 50; height: parent.height
                    verticalAlignment: Text.AlignVCenter
                    s: root.s
                    color: line.ink
                    font.bold: line.lit
                    text: entry.modelData.text
                }
                Sign {
                    readonly property bool checked: entry.modelData.buttonType !== QsMenuButtonType.None && entry.modelData.checkState !== Qt.Unchecked
                    visible: entry.modelData.hasChildren || checked
                    anchors { right: parent.right; rightMargin: 22; verticalCenter: parent.verticalCenter }
                    width: 16; height: 16
                    name: entry.modelData.hasChildren ? entry.open ? "more" : "go" : "tick"
                    ink: line.ink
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
