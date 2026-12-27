import QtQuick
import Quickshell.Services.SystemTray

// The programs in the tray, for a bar. Their menus look different in every theme: `asks` is for a click that wants one.
Row {
    id: root
    property color ink
    property color lit
    property var tip: null           // the BarWord of the theme
    property real side: 32           // of each
    readonly property int many: SystemTray.items.values.filter(item => item.status !== Status.Passive).length
    readonly property real bare: many * side
    readonly property int one: 1
    signal asks(var item, var sign)

    visible: many > 0
    height: parent?.height ?? 0
    Repeater {
        model: SystemTray.items
        TraySign {
            id: sign
            required property var modelData
            readonly property string word: app.name.toLowerCase()
            width: root.side; height: root.height
            ink: root.ink; lit: root.lit
            app: Apps.ofTray(modelData)
            visible: modelData.status !== Status.Passive
            on: modelData.status === Status.NeedsAttention
            MouseArea {
                anchors { fill: parent; topMargin: -root.y }     // up to the edge of the screen
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onContainsMouseChanged: root.tip?.over(sign, containsMouse)
                onClicked: event => {
                    if (event.button === Qt.MiddleButton) sign.modelData.secondaryActivate();
                    else if (event.button === Qt.LeftButton && !sign.modelData.onlyMenu) sign.modelData.activate();
                    else if (sign.modelData.hasMenu) root.asks(sign.modelData, sign);
                }
            }
        }
    }
}
