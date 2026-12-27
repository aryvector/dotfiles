import QtQuick
import Quickshell

// The entries of a tray menu. A submenu opens in place, under its entry.
Column {
    id: root
    required property var t
    required property var menu
    property int depth: 0
    required property var c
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
                width: parent.width
                height: entry.modelData.isSeparator ? 14 : 42
                color: over.containsMouse && entry.modelData.enabled && !entry.modelData.isSeparator ? root.c.lit : "transparent"
                readonly property color ink: !entry.modelData.enabled ? root.c.muted : over.containsMouse ? root.c.ink : root.c.fg

                Rectangle {
                    visible: entry.modelData.isSeparator
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: 2
                    color: root.c.line
                }
                Text {
                    visible: !entry.modelData.isSeparator
                    anchors { left: parent.left; leftMargin: 16 + 20 * root.depth; right: mark.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    text: entry.modelData.text
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: parent.ink
                    renderType: Text.NativeRendering
                    font { family: root.t.fonts.mono; pixelSize: 22; hintingPreference: Font.PreferNoHinting }
                }
                Text {
                    id: mark
                    anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                    text: entry.modelData.hasChildren ? entry.open ? "-" : "+"
                        : entry.modelData.buttonType === QsMenuButtonType.None ? "" : entry.modelData.checkState === Qt.Unchecked ? "[ ]" : "[x]"
                    color: parent.ink
                    renderType: Text.NativeRendering
                    font { family: root.t.fonts.mono; pixelSize: 22; hintingPreference: Font.PreferNoHinting }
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
