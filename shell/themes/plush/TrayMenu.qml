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
                visible: entry.modelData.isSeparator
                width: parent.width; height: 16
                Rectangle { y: 7; width: parent.width; height: 3; radius: 2; color: root.c.seam }
            }
            Entry {
                visible: !entry.modelData.isSeparator
                x: 18 * root.depth; width: parent.width - x
                height: 44
                t: root.t; c: root.c
                mark: entry.modelData.buttonType !== QsMenuButtonType.None
                on: entry.modelData.checkState !== Qt.Unchecked
                can: entry.modelData.enabled
                text: entry.modelData.text
                note: entry.modelData.hasChildren ? entry.open ? "less" : "more" : ""
                onClicked: {
                    if (entry.modelData.hasChildren) return entry.flip();
                    entry.modelData.triggered();
                    root.done();
                }
            }
            Loader { id: sub; width: parent.width; onLoaded: item.done.connect(root.done) }
        }
    }
}
