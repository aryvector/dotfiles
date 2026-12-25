import QtQuick

// What stands inside the bracket when there is no picture: a sight whose rim counts the hours and the minutes of the day.
Item {
    id: root
    required property var k
    required property date now
    property string hint
    readonly property real size: Math.min(width, height) * 0.8
    readonly property int minute: now.getMinutes()
    readonly property int hour: now.getHours()

    component Rim: Repeater {
        id: rim
        property real radius
        property int lit
        property real tick: 14
        property real thick: 3
        property int strong: 5
        Rectangle {
            required property int index
            readonly property bool major: index % rim.strong === 0
            x: root.width / 2 - width / 2
            y: root.height / 2 - rim.radius
            width: rim.thick
            height: major ? rim.tick : rim.tick * 0.6
            antialiasing: true
            color: index < rim.lit ? root.k.c.acc : major ? root.k.c.muted : root.k.c.edge
            transform: Rotation { origin { x: rim.thick / 2; y: rim.radius } angle: 360 / rim.count * index }
        }
    }
    Rectangle { anchors.fill: parent; color: root.k.c.panel }
    Rectangle { x: 28; width: parent.width - 56; height: 1; y: parent.height / 2; color: root.k.c.line }
    Rectangle { y: 28; height: parent.height - 56; width: 1; x: parent.width / 2; color: root.k.c.line }
    Repeater {
        model: [1, 0.78, 0.5]
        Rectangle {
            required property real modelData
            anchors.centerIn: parent
            width: root.size * modelData; height: width; radius: width / 2
            color: modelData === 0.5 ? root.k.c.bg : "transparent"
            border { width: 1; color: root.k.c.edge }
        }
    }
    Rim { model: 60; radius: root.size / 2 - 8; lit: root.minute + 1; tick: 26 }
    Rim { model: 24; radius: root.size * 0.39 - 10; lit: root.hour + 1; tick: 34; thick: 5; strong: 6 }
    Bracket { anchors.centerIn: parent; width: root.size * 0.42; height: width * 0.62; ink: root.k.c.acc; arm: 26; thick: 3 }
    Column {
        anchors.centerIn: parent
        spacing: 4
        Jp { k: root.k; anchors.horizontalCenter: parent.horizontalCenter; text: root.k.kanji ?? ""; font { pixelSize: root.size * 0.085; weight: Font.Bold } }
        Mono { k: root.k; anchors.horizontalCenter: parent.horizontalCenter; text: root.k.name ?? ""; font { pixelSize: 20; bold: true } }
        Mono { k: root.k; visible: text; anchors.horizontalCenter: parent.horizontalCenter; text: root.hint; color: root.k.c.muted; font.pixelSize: 14 }
    }
}
