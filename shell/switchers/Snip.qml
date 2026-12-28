import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

// What a screenshot is taken of: the screens go dark, and a small bar says how to choose. bin/aryshell opens it over the frozen
// picture and reads `file` once it is gone: "x,y wxh", "all", or no file when nothing was chosen.
Scope {
    id: root
    required property var boxes         // the windows one can see, the front one first: { x, y, w, h }
    required property string file
    property string kind: "area"        // or "window"
    signal finished
    property var from: null             // where the drag began; every point here counts over all screens
    property var to: null
    readonly property var drawn: from && to ? { x: Math.min(from.x, to.x), y: Math.min(from.y, to.y), w: Math.abs(to.x - from.x), h: Math.abs(to.y - from.y) } : null
    readonly property var under: kind === "window" && to ? boxes.find(b => to.x >= b.x && to.x < b.x + b.w && to.y >= b.y && to.y < b.y + b.h) ?? null : null
    readonly property var lit: kind === "window" ? under : drawn

    FileView { id: answer; path: root.file; blockWrites: true; printErrors: false }
    function take(b) { say(`${Math.round(b.x)},${Math.round(b.y)} ${Math.round(b.w)}x${Math.round(b.h)}`) }
    function say(words) { answer.setText(words); finished() }

    Variants {
        model: Quickshell.screens
        ThemedWindow {
            id: w
            required property var modelData
            readonly property var own: ({ x: modelData.x, y: modelData.y, w: modelData.width, h: modelData.height })
            readonly property rect hole: root.lit ? Qt.rect(root.lit.x - own.x, root.lit.y - own.y, root.lit.w, root.lit.h) : Qt.rect(0, 0, 0, 0)
            screen: modelData
            WlrLayershell.namespace: "aryshell-snip"
            WlrLayershell.keyboardFocus: Hyprland.focusedMonitor?.name === modelData.name ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            Item {
                anchors.fill: parent
                clip: true
                focus: true
                Keys.onPressed: event => {
                    event.accepted = true;
                    if (event.key === Qt.Key_Escape) root.finished();
                    else if (event.key === Qt.Key_1) root.kind = "area";
                    else if (event.key === Qt.Key_2) root.kind = "window";
                    else if (event.key === Qt.Key_3 || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) root.take(w.own);
                    else if (event.key === Qt.Key_4 && Quickshell.screens.length > 1) root.say("all");
                }

                // Dark everywhere but in what will be taken.
                component Dark: Rectangle { color: "#8c000000" }
                Dark { width: parent.width; height: Math.max(0, Math.min(parent.height, w.hole.y)) }
                Dark { y: Math.max(0, w.hole.y + w.hole.height); width: parent.width; height: Math.max(0, parent.height - y) }
                Dark { y: Math.max(0, w.hole.y); width: Math.max(0, w.hole.x); height: Math.max(0, w.hole.y + w.hole.height - y) }
                Dark { x: Math.max(0, w.hole.x + w.hole.width); y: Math.max(0, w.hole.y); width: Math.max(0, parent.width - x); height: Math.max(0, w.hole.y + w.hole.height - y) }
                Rectangle { visible: !!root.lit; x: w.hole.x - 3; y: w.hole.y - 3; width: w.hole.width + 6; height: w.hole.height + 6; color: "transparent"; border { width: 1; color: "#000000" } }
                Rectangle { visible: !!root.lit; x: w.hole.x - 2; y: w.hole.y - 2; width: w.hole.width + 4; height: w.hole.height + 4; color: "transparent"; border { width: 2; color: "#ffffff" } }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: root.kind === "area" ? Qt.CrossCursor : Qt.PointingHandCursor
                    function at(event) { return Qt.point(w.own.x + event.x, w.own.y + event.y) }
                    onPressed: event => { if (event.button === Qt.RightButton) return root.finished(); root.to = at(event); if (root.kind === "area") root.from = root.to }
                    onPositionChanged: event => root.to = at(event)
                    onReleased: event => {
                        if (event.button !== Qt.LeftButton) return;
                        if (root.kind === "window") { if (root.under) root.take(root.under); return }
                        const box = root.drawn;
                        root.from = null;
                        if (box?.w > 3 && box?.h > 3) root.take(box);
                    }
                }

                Item {
                    id: bar
                    readonly property real unit: Math.min(w.screen.height / 1440, w.screen.width / 1440)
                    visible: !root.from
                    anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 28 * unit }
                    width: box.width * unit; height: box.height * unit
                    Rectangle {
                        id: box
                        width: tools.width + 24; height: 112
                        scale: bar.unit; transformOrigin: Item.TopLeft
                        color: w.c.bg
                        radius: w.s.radius
                        border { width: w.s.line; color: w.colour(w.s.edge) }
                        MouseArea { anchors.fill: parent; hoverEnabled: true }      // between the buttons nothing is chosen
                        Row {
                            id: tools
                            anchors.centerIn: parent
                            Repeater {
                                model: [
                                    ["area", "1", "M4 10 V4 H10 M16 4 H18 M24 4 H28 V10 M28 16 V18 M28 24 V28 H22 M16 28 H14 M8 28 H4 V22 M4 16 V14"],
                                    ["window", "2", "M4 6 H28 V26 H4 Z M4 12 H28"],
                                    ["screen", "3", "M3 5 H29 V23 H3 Z M16 23 V28 M10 28 H22"],
                                    ...(Quickshell.screens.length > 1 ? [["all screens", "4", "M3 9 H18 V21 H3 Z M18 13 H29 V25 H14 V21"]] : []),
                                    ["close", "esc", "M7 7 L25 25 M25 7 L7 25"]
                                ]
                                Rectangle {
                                    id: button
                                    required property var modelData
                                    readonly property bool on: root.kind === modelData[0]
                                    readonly property color tone: on ? w.inFill : w.c.fg
                                    width: Math.max(104, name.implicitWidth + 28); height: 88
                                    radius: w.corner
                                    color: on ? w.fill : over.containsMouse ? w.c.ghost : "transparent"
                                    Shape {
                                        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 10 }
                                        width: 32; height: 32
                                        preferredRendererType: Shape.CurveRenderer
                                        ShapePath { strokeColor: button.tone; strokeWidth: 2.6; fillColor: "transparent"; capStyle: ShapePath.FlatCap; joinStyle: ShapePath.MiterJoin; PathSvg { path: button.modelData[2] } }
                                    }
                                    component Words: Text { anchors.horizontalCenter: parent.horizontalCenter; textFormat: Text.PlainText; font { family: w.t.fonts[w.s.words]; pixelSize: 16; features: { "calt": 0 } } }
                                    Words { id: name; y: 46; text: button.modelData[0]; color: button.tone }
                                    Words { y: 66; text: button.modelData[1]; color: button.on ? w.inFill : w.c.muted; font.pixelSize: 13 }
                                    MouseArea {
                                        id: over
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onEntered: root.to = null
                                        onClicked: ({ close: () => root.finished(), screen: () => root.take(w.own), "all screens": () => root.say("all") }[button.modelData[0]] ?? (() => root.kind = button.modelData[0]))()
                                    }
                                }
                            }
                        }
                    }
                }

                // How large it is, in pixels of the desktop.
                Rectangle {
                    visible: !!root.lit && root.lit.x >= w.own.x && root.lit.x < w.own.x + w.own.w && root.lit.y + root.lit.h > w.own.y && root.lit.y < w.own.y + w.own.h
                    x: Math.max(8, Math.min(parent.width - width - 8, w.hole.x)); y: w.hole.y + w.hole.height + height + 16 < parent.height ? w.hole.y + w.hole.height + 10 : Math.max(8, w.hole.y + w.hole.height - height - 10)
                    width: size.implicitWidth + 20; height: size.implicitHeight + 10
                    radius: w.corner
                    color: w.c.bg
                    border { width: 1; color: w.colour(w.s.edge) }
                    Text { id: size; anchors.centerIn: parent; text: root.lit ? `${Math.round(root.lit.w)} × ${Math.round(root.lit.h)}` : ""; color: w.c.fg; font { family: w.t.fonts[w.s.words]; pixelSize: 18 } }
                }
            }
        }
    }
}
