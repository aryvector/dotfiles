import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.core
import qs.services
import "skin.js" as Skin

// The running head: the name of the magazine, the pages, what is on this one.
Rectangle {
    id: root
    required property var t
    property var bar: null                // its window, for what it opens; without one it is only a picture
    property int shown: Windows.currentOn(bar?.screen?.name)
    readonly property var front: Windows.frontOn(bar?.screen?.name)
    readonly property var page: Windows.teams[shown] ?? null
    property string app: Command.open ? "launcher" : front ? Apps.of(front).name : page ? "page " + page.mark : ""
    property string title: Command.open ? Command.query : front ? front.title : page?.windows.length ? `${page.windows.length} open` : "nothing open"
    readonly property var s: Skin.of(t, Look.light)
    readonly property real start: left.x + said.x + app.width + 14       // where the title begins

    // What gives way when all of it does not fit: 1, the song and the gaps get narrower; 2, the page has no name; 3, the song is not
    // there, and the pages stand closer. The title takes what is left. Only widths that the answer does not change.
    readonly property int level: bar ? [0, 1, 2].find(n => 40 + brand.implicitWidth + 32 + Marks.sum(tabs, "bare") + (n < 2 ? Marks.sum(tabs, "full") : 0) + 30
        + Math.min(app.implicitWidth + title.implicitWidth + 10, n ? 160 : 440) + 30 + status.need(n) + 40 <= width) ?? 3 : 0

    height: 72
    color: s.bg

    function enter(team) {
        if (team) Windows.enter(team);
    }

    Rectangle { x: 40; y: 68; width: parent.width - 80; height: 4; color: root.s.fg }

    Row {
        id: left
        x: 40
        height: 68
        spacing: 26

        Dela {
            id: brand
            head: true
            anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: 7 }
            s: root.s
            textFormat: Text.StyledText
            text: `${Quickshell.env("USER")}/index<font color="${root.s.accText}">_</font>`
            MouseArea { anchors { fill: parent; margins: -12 } onClicked: Hyprland.dispatch('hl.dsp.event("aryshell command")') }
        }
        Row {
            id: tabs
            anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: 7 }
            leftPadding: 6
            spacing: root.level > 2 ? 3 : 8
            Repeater {
                model: Windows.teams
                Item {
                    id: tab
                    required property var modelData
                    required property int index
                    readonly property bool on: index === root.shown
                    readonly property bool none: !on && !modelData.windows.length
                    readonly property real lean: 0.2493 * height / 2
                    readonly property string word: !on && root.level > 2 ? modelData.mark : Windows.called(modelData, !on || root.level > 1 && modelData.id > 0)
                    readonly property real bare: 58
                    readonly property real full: on ? Math.min(whole.advanceWidth, 160) - 22 : 0
                    TextMetrics { id: whole; font: name.font; text: Windows.called(tab.modelData, !tab.on) }
                    width: root.level > 2 ? Math.max(42, name.width + 20) : Math.max(50, name.width + 28)
                    height: 38
                    Poly {
                        readonly property real edge: tab.none ? 1 : 1.5
                        points: [[tab.lean + edge, edge], [tab.width + tab.lean - edge, edge], [tab.width - tab.lean - edge, tab.height - edge], [edge - tab.lean, tab.height - edge]]
                        fill: tab.on ? root.s.acc : "transparent"
                        stroke: tab.none ? root.s.muted : tab.on && !Look.light ? root.s.acc : root.s.fg
                        thick: 2 * edge
                        dashed: tab.none
                    }
                    Dela {
                        id: name
                        head: true
                        anchors.centerIn: parent
                        s: root.s
                        color: tab.on ? root.s.black : tab.none ? root.s.muted : root.s.fg
                        font.pixelSize: 20
                        width: Math.min(implicitWidth, tab.on && root.level < 2 ? 160 : 80)
                        elide: Text.ElideRight
                        text: tab.word
                    }
                    MouseArea {
                        anchors { fill: parent; topMargin: -14; bottomMargin: -10 }
                        onClicked: root.enter(tab.modelData)
                    }
                }
            }
        }
        Row {
            id: said
            anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: 7 }
            leftPadding: 4
            spacing: 10
            Mono { id: app; s: root.s; width: Math.min(implicitWidth, 240); font.bold: true; text: root.app }
            Mono {
                id: title
                s: root.s
                width: Math.min(implicitWidth, Math.max(1, root.width - 66 - status.width - root.start))
                text: root.title.toLowerCase() === root.app.toLowerCase() ? "" : root.title.replace(/\s+/g, " ")
            }
        }
    }
    Status {
        id: status
        anchors { right: parent.right; rightMargin: 40; verticalCenter: left.verticalCenter; verticalCenterOffset: 7 }
        s: root.s
        t: root.t
        bar: root.bar
        level: root.level
    }
}
