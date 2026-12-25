import QtQuick
import qs.services

// The window that has the lock, whole and large in its bracket, and the readout beside it. It draws the picture of the
// map again, so it costs no second capture.
Item {
    id: root
    required property var k
    required property real unit
    property var w: null
    property var team: null
    property var view: null
    property real entry: 1
    readonly property var o: w?.lastIpcObject ?? {}
    readonly property bool pictured: view?.hasContent ?? false
    // Hyprland squeezes a window among many to nothing, or to less than that.
    readonly property bool sized: o.size?.[0] > 8 && o.size[1] > 8
    readonly property size source: pictured ? view.sourceSize : sized ? Qt.size(o.size[0], o.size[1]) : Qt.size(1280, 720)
    readonly property real fit: Math.min((width - 640) / source.width, (height - 24) / source.height, 1 / unit)

    Rectangle {
        id: frame
        anchors.verticalCenter: parent.verticalCenter
        x: 12 + Math.max(0, (root.width - 640 - width) / 2)
        width: root.w ? root.source.width * root.fit : root.width - 640
        height: root.w ? root.source.height * root.fit : root.height - 24
        color: root.k.c.card
        Rectangle { anchors { fill: parent; margins: -1 } color: "transparent"; border { width: 1; color: root.k.c.edge } }
        ShaderEffectSource {
            anchors.fill: parent
            visible: root.pictured
            sourceItem: root.pictured ? root.view : null
            textureSize: Qt.size(Math.round(width * root.unit), Math.round(height * root.unit))
        }
        Column {
            visible: !root.pictured
            anchors.centerIn: parent
            spacing: 14
            Emblem { visible: root.w; k: root.k; w: root.w; width: Math.min(160, frame.height * 0.5); height: width; anchors.horizontalCenter: parent.horizontalCenter }
            Mono { k: root.k; visible: !root.w; text: root.team?.mark ?? ""; color: root.k.c.line; font { pixelSize: 260; bold: true } anchors.horizontalCenter: parent.horizontalCenter }
            Mono { k: root.k; color: root.k.c.muted; text: !root.w ? "no window in this sector" : Apps.of(root.w).emblem === "bitwarden" ? "never shown on the map" : ""; anchors.horizontalCenter: parent.horizontalCenter }
        }
        Bracket { anchors { fill: parent; margins: -10 - 30 * (1 - root.entry) } ink: root.k.c.acc; arm: 44; thick: 4 }
    }

    Column {
        x: root.width - 560
        anchors.verticalCenter: parent.verticalCenter
        width: 560
        Tag { k: root.k; text: "lock" }
        Item { width: 1; height: 18 }
        Row {
            spacing: 20
            Emblem { visible: root.w; k: root.k; w: root.w; width: 96; height: 96 }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                Mono { k: root.k; width: 440; text: root.w ? Apps.of(root.w).name.toLowerCase() : "empty sector"; font { pixelSize: 44; bold: true; letterSpacing: -0.9 } }
                Mono { k: root.k; width: 440; text: root.w ? Apps.title(root.w) : "release to go there"; color: root.k.c.muted; font.pixelSize: 18 }
            }
        }
        Item { width: 1; height: 26 }
        Repeater {
            model: [
                ["sector", `${root.team?.mark ?? ""} ${root.team?.name ?? ""}`],
                ["windows", String(root.team?.windows.length ?? 0)],
                ...root.o.size ? [["state", root.o.fullscreen ? "fullscreen" : root.o.floating ? "floating" : "tiled"], ["size", root.sized ? `${root.o.size[0]} × ${root.o.size[1]}` : "no room left"], ["place", `x ${root.o.at[0]} · y ${root.o.at[1]}`]] : [],
                ...root.w?.monitor ? [["screen", root.w.monitor.name]] : []
            ]
            Item {
                required property var modelData
                width: 560; height: 42
                Mono { k: root.k; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData[0]; color: root.k.c.muted; font.pixelSize: 16 }
                Mono { k: root.k; x: 150; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData[1]; font { pixelSize: 18; bold: true } }
                Dash { k: root.k; y: 41; width: parent.width }
            }
        }
    }
}
