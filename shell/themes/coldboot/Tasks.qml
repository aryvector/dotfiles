import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services
import "signs.js" as Signs

// The lower panel: a key that shows the desktop, a button for each window here, and the workspaces by their signs. Snow lies on it.
PanelWindow {
    id: root
    required property var t
    required property var c
    property int letter: 32
    required property real unit
    required property var desk             // Desktop.qml of this screen: while it is bare its small windows have buttons too
    readonly property string name: screen?.name ?? ""
    readonly property real wide: (screen?.width ?? 2560) / unit
    readonly property var team: Windows.teams[Windows.currentOn(name)] ?? null
    readonly property var front: Windows.frontOn(name)
    readonly property bool bare: Windows.bare.includes(name)
    readonly property int snow: 8          // what stands out above the panel

    anchors { left: true; right: true; bottom: true }
    implicitHeight: (48 + snow) * unit
    exclusiveZone: Math.round(48 * unit)
    color: "transparent"
    mask: Region { item: panel }
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "aryshell-dock"

    BarWord { id: tip; bar: root; above: true; reach: 54; look: Tip { t: root.t; c: root.c } }
    Choices { id: choices; t: root.t; c: root.c; bar: root; above: true }

    Item {
        id: panel
        y: root.snow * root.unit
        width: root.wide; height: 48
        scale: root.unit
        transformOrigin: Item.TopLeft

        Face { c: root.c; anchors.fill: parent }
        Rectangle { width: parent.width; height: 2; color: root.c.edge }
        MouseArea {      // the wheel, as on the upper one
            property int turned: 0
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            onWheel: event => {
                turned += event.angleDelta.y;
                if (Math.abs(turned) < 120) return;
                Hyprland.dispatch(`function() require("aryshell.go").turn(${turned > 0 ? 1 : -1}) end`);
                turned = 0;
            }
        }

        Plate {
            id: show
            readonly property string word: root.bare ? "back to the windows" : "the desktop"
            c: root.c
            x: 8; y: 4; width: 48; height: 42
            on: root.bare
            hot: over.containsMouse
            Art { anchors.centerIn: parent; name: "s-desk"; night: !!root.c.night }
            MouseArea {
                id: over
                anchors.fill: parent
                hoverEnabled: true
                onContainsMouseChanged: tip.over(show, containsMouse)
                onClicked: {
                    if (!root.bare) return Windows.enter({ to: String(Windows.fresh) });
                    const last = Windows.all.filter(w => w !== Windows.front).sort((a, b) => Windows.age(a) - Windows.age(b))[0];
                    if (last) Windows.go(last);
                }
            }
        }

        Row {
            id: tasks
            readonly property var windows: Windows.all.filter(w => root.team?.windows.includes(w))      // as they were opened: each keeps its place
            readonly property var small: root.bare ? root.desk?.small ?? [] : []
            readonly property real each: 2 * Math.floor(Math.min(296, (pager.x - 72 - 24) / Math.max(1, windows.length + small.length) - 8) / 2)
            x: 68; y: 4
            spacing: 8
            component Task: Plate {
                id: task
                property alias sign: sign.data
                property string text
                readonly property string word: name.truncated ? text : ""
                signal clicked(var event)
                c: root.c
                width: tasks.each; height: 42
                hot: area.containsMouse
                Item { id: sign; x: 8; y: 3; width: 36; height: 36 }
                Mono { id: name; t: root.t; size: root.letter; x: 52; anchors.verticalCenter: parent.verticalCenter; width: Math.max(0, parent.width - 62); text: task.text; color: root.c.fg }
                MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton; onContainsMouseChanged: tip.over(task, containsMouse); onClicked: event => task.clicked(event) }
            }
            Repeater {
                model: ScriptModel { values: tasks.windows }
                Task {
                    id: one
                    required property var modelData
                    on: modelData === root.front
                    text: Apps.title(modelData) || Apps.of(modelData).name
                    sign: AppSign { t: root.t; c: root.c; w: one.modelData }
                    onClicked: event => event.button === Qt.LeftButton ? Windows.go(modelData) : event.button === Qt.MiddleButton ? Windows.close(modelData) : choices.ask(modelData, one)
                }
            }
            Repeater {
                model: tasks.small       // [name, title, drawing]
                Task {
                    id: little
                    required property var modelData
                    on: root.desk?.front === modelData[0]
                    text: modelData[1]
                    sign: Art { anchors.centerIn: parent; name: little.modelData[2]; size: name.startsWith("s-") ? 2 : 1; night: !!root.c.night }
                    onClicked: root.desk.press(modelData[0])
                }
            }
        }

        // The workspaces: the first six always, the others when they are there.
        Row {
            id: pager
            anchors { right: parent.right; rightMargin: 4 }
            y: 4
            spacing: 2
            Repeater {
                model: [...Array.from({ length: 6 }, (_, i) => i + 1), ...Windows.teams.map(team => team.id).filter(id => id < 1 || id > 6)]
                Plate {
                    id: space
                    required property int modelData
                    readonly property var team: Windows.teams.find(team => team.id === modelData) ?? null
                    readonly property bool here: !!team && team === root.team
                    readonly property string word: Windows.called(modelData)
                    c: root.c
                    on: here
                    hot: there.containsMouse
                    width: 54; height: 42
                    Mono { t: root.t; anchors.centerIn: parent; bold: space.here; text: Signs.kanji(space.modelData, space.team?.name); color: space.here ? root.c.hot : space.team?.windows.length ? root.c.fg : root.c.edgeOff; opacity: space.here || space.team?.windows.length ? 1 : 0.7 }
                    MouseArea { id: there; anchors.fill: parent; hoverEnabled: true; onContainsMouseChanged: tip.over(space, containsMouse); onClicked: Windows.enter(space.team ?? { to: String(space.modelData) }) }
                }
            }
        }
        Item { width: parent.width; Lies { low: true } }
    }
}
