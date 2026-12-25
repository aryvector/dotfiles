import QtQuick

// The games played last as volumes on a shelf: the hours, the name on the spine, the launcher. The more hours, the taller.
Item {
    id: root
    required property var s
    property var games: []         // from services/Games.qml
    property int on: 0
    property real volume: 104      // as wide as one may be
    property bool pressable: false
    signal picked(int index)
    signal moved(int index, var area, var event)
    readonly property int most: Math.max(1, ...games.map(game => game.hours))
    height: 309

    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 5; color: root.s.fg }
    Row {
        anchors { bottom: parent.bottom; bottomMargin: 5 }
        spacing: 10
        Repeater {
            model: root.games
            Rectangle {
                id: spine
                required property var modelData
                required property int index
                readonly property bool on: index === root.on
                readonly property color ink: on ? root.s.black : root.s.fg
                anchors.bottom: parent.bottom
                width: Math.min(root.volume, (root.width + 10) / root.games.length - 10)
                height: 238 + 62 * Math.sqrt(modelData.hours / root.most)
                color: on ? root.s.acc : root.s.card
                border { width: 3; color: on && root.s.bg === root.s.black ? root.s.acc : root.s.fg }
                Dots { visible: !spine.on && spine.index % 4 === 1; x: 3; width: parent.width - 6; anchors.bottom: parent.bottom; height: 84; grow: true; ink: root.s.fg; opacity: 0.5 }
                Mono { anchors.horizontalCenter: parent.horizontalCenter; y: 9; s: root.s; color: spine.ink; font { pixelSize: 16; bold: true } text: spine.modelData.hours ? spine.modelData.hours + "h" : "" }
                Item {
                    x: (parent.width - 30) / 2; y: 40
                    width: 30; height: parent.height - 84
                    Dela {
                        x: 30
                        width: parent.height
                        height: 30
                        rotation: 90
                        transformOrigin: Item.TopLeft
                        elide: Text.ElideRight
                        verticalAlignment: Text.AlignVCenter
                        topPadding: 0; bottomPadding: 0
                        s: root.s
                        color: spine.ink
                        font.pixelSize: 20
                        fontSizeMode: Text.HorizontalFit
                        minimumPixelSize: 15
                        text: spine.modelData.name
                    }
                }
                Rectangle {
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 8 }
                    width: launcher.width + 10; height: 24
                    color: parent.color
                    Mono { id: launcher; anchors.centerIn: parent; s: root.s; color: spine.ink; font { pixelSize: 16; bold: true } text: spine.modelData.launcher }
                }
                MouseArea { anchors.fill: parent; enabled: root.pressable; hoverEnabled: enabled; onClicked: root.picked(spine.index); onPositionChanged: event => root.moved(spine.index, this, event) }
            }
        }
    }
}
