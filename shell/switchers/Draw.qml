import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland

// Drawing on a screenshot, in the frame of the settings window. The first picture stays as it is; the new one has its own
// file and as many pixels as the first, whatever size it is shown at. Everything in `view` is in pixels of the picture.
ThemedWindow {
    id: root
    required property string file
    signal finished
    readonly property var inks: ["#e5262b", "#ffc400", "#1f7bff", "#ffffff", "#000000"]
    property color ink: inks[0]
    property string tool: "arrow"
    property var done: []           // { kind, x, y, w, h, points, ink }, the last one is what undo takes away
    property var now: null          // the one under the pointer
    property string said
    property bool sure: false       // Escape was pressed once
    readonly property bool ready: picture.status === Image.Ready
    readonly property var cut: done.filter(m => m.kind === "cut").pop() ?? { x: 0, y: 0, w: picture.implicitWidth, h: picture.implicitHeight }
    readonly property real thick: Math.max(3, Math.round(Math.max(picture.implicitWidth, picture.implicitHeight) / 400))
    onDoneChanged: { sure = false; said = "" }

    // The ink as text: the colour itself would follow the next choice. Whole pixels, and those the box only touches too: nothing at its edge may show through.
    function mark(a, b) {
        const x = Math.floor(Math.min(a.x, b.x)), y = Math.floor(Math.min(a.y, b.y));
        return { kind: tool, ink: String(ink), points: tool === "pen" ? [...(now?.points ?? [a]), b] : [a, b], x: x, y: y, w: Math.ceil(Math.max(a.x, b.x)) - x, h: Math.ceil(Math.max(a.y, b.y)) - y };
    }
    function undo() { done = done.slice(0, -1) }
    function leave() {
        if (!done.length || sure) return finished();
        sure = true; said = "esc again throws the drawing away";
    }
    // The clipboard gets it both ways. A picture that is only copied has no file afterwards.
    function finish(keep) {
        if (!ready || now) return;
        const at = Qt.formatDateTime(new Date(), "HH-mm-ss");
        const out = keep ? `${file.replace(/\.\w+$/, "")}_drawn_${at}.png` : `${Quickshell.env("XDG_RUNTIME_DIR")}/aryshell-drawn-${at}.png`;
        const begun = view.grabToImage(result => {
            if (!result.saveToFile(out)) return said = `it could not be written to ${out}`;
            Quickshell.execDetached(["sh", "-c", 'wl-copy --type image/png <"$1"; if [ "$2" = true ]; then notify-send -a screenshot -i "$1" "Drawing saved and copied" "${1##*/}"; else notify-send -a screenshot -t 4000 "Drawing copied"; rm -f "$1"; fi', "sh", out, String(keep)]);
            finished();
        }, Qt.size(cut.w, cut.h));
        if (!begun) said = "the picture could not be made";
    }

    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "aryshell-draw"

    component Words: Text { color: root.c.fg; textFormat: Text.PlainText; font { family: root.t.fonts[root.s.words]; pixelSize: 16; features: { "calt": 0 } } }
    component Mark: Item {
        id: mark
        property var m
        readonly property bool line: m?.kind === "arrow" || m?.kind === "pen"
        readonly property real turn: line ? Math.atan2(m.points[1].y - m.points[0].y, m.points[1].x - m.points[0].x) : 0
        readonly property real head: root.thick * 5
        function back(side) { const end = m.points[1]; return Qt.point(end.x - head * Math.cos(turn + side), end.y - head * Math.sin(turn + side)) }
        Rectangle {
            visible: mark.m?.kind === "box" || mark.m?.kind === "hide"
            x: mark.m?.x ?? 0; y: mark.m?.y ?? 0; width: mark.m?.w ?? 0; height: mark.m?.h ?? 0
            antialiasing: false
            color: mark.m?.kind === "hide" ? "#000000" : "transparent"
            border { width: mark.m?.kind === "box" ? root.thick : 0; color: mark.m?.ink ?? "black" }
        }
        Shape {
            visible: mark.line
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: mark.m?.ink ?? "black"; strokeWidth: root.thick; fillColor: "transparent"
                capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                PathPolyline { path: mark.line ? mark.m.points : [] }
            }
            ShapePath {
                strokeColor: mark.m?.ink ?? "black"; strokeWidth: root.thick; fillColor: "transparent"
                capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                PathPolyline { path: mark.m?.kind === "arrow" ? [mark.back(0.5), mark.m.points[1], mark.back(-0.5)] : [] }
            }
        }
    }
    component Tool: Rectangle {
        id: button
        property string name
        property string icon
        property bool on: false
        property bool can: true
        signal clicked
        width: 92; height: 80
        radius: root.corner
        opacity: can ? 1 : 0.35
        color: on ? root.fill : over.hovered && can ? root.c.ghost : "transparent"
        readonly property color tone: on ? root.inFill : root.c.fg
        Shape {
            x: 30; y: 10; width: 32; height: 32
            preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeColor: button.tone; strokeWidth: 2.6; fillColor: button.name === "hide" ? button.tone : "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin; PathSvg { path: button.icon } }
        }
        Words { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 9 } text: button.name; color: button.tone }
        HoverHandler { id: over }
        TapHandler { enabled: button.can; onTapped: button.clicked() }
    }

    Rectangle { anchors.fill: parent; color: root.c.bg; opacity: 0.55; MouseArea { anchors.fill: parent; onWheel: {} } }
    Item {
        id: sheet
        anchors.centerIn: parent
        width: root.width / root.unit - 160; height: 1300
        scale: root.unit
        focus: true
        Keys.onPressed: event => {
            const k = event.key, control = event.modifiers & Qt.ControlModifier;
            event.accepted = true;
            if (k === Qt.Key_Escape) root.leave();
            else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_S) root.finish(true);
            else if (control && k === Qt.Key_C) root.finish(false);
            else if (k === Qt.Key_U || k === Qt.Key_Backspace || control && k === Qt.Key_Z) root.undo();
            else if (control || root.now) return;
            else if (k >= Qt.Key_1 && k < Qt.Key_1 + root.inks.length) root.ink = root.inks[k - Qt.Key_1];
            else root.tool = { [Qt.Key_A]: "arrow", [Qt.Key_B]: "box", [Qt.Key_P]: "pen", [Qt.Key_H]: "hide", [Qt.Key_C]: "cut" }[k] ?? root.tool;
        }
        SettingsFrame { anchors.fill: parent; w: root; title: "draw"; section: "screenshot"; onClosed: root.leave() }

        Item {
            id: room
            anchors { fill: parent; leftMargin: 40; rightMargin: 40; topMargin: 126; bottomMargin: 172 }
            Item {
                id: view
                anchors.centerIn: parent
                width: root.cut.w; height: root.cut.h
                scale: Math.min(3, room.width / Math.max(1, width), room.height / Math.max(1, height))
                clip: true
                Item {
                    x: -root.cut.x; y: -root.cut.y
                    Image { id: picture; source: "file://" + root.file.split("/").map(encodeURIComponent).join("/"); asynchronous: true; cache: false; mipmap: true }
                    Repeater { model: root.done; Mark { required property var modelData; m: modelData } }
                    Mark { m: root.now?.kind === "cut" ? null : root.now }
                }
            }
            // Not in the picture: what is left when the box is let go, and the edge of the whole.
            Rectangle { anchors.centerIn: view; width: view.width * view.scale + 2; height: view.height * view.scale + 2; color: "transparent"; border { width: 1; color: root.hair } }
            Rectangle {
                visible: root.now?.kind === "cut"
                x: view.x + view.width / 2 + ((root.now?.x ?? 0) - root.cut.x - view.width / 2) * view.scale
                y: view.y + view.height / 2 + ((root.now?.y ?? 0) - root.cut.y - view.height / 2) * view.scale
                width: (root.now?.w ?? 0) * view.scale; height: (root.now?.h ?? 0) * view.scale
                color: Qt.alpha(root.accent, 0.2)
                border { width: 2; color: root.accent }
            }
            MouseArea {
                anchors.centerIn: view
                width: view.width * view.scale; height: view.height * view.scale
                enabled: root.ready
                cursorShape: Qt.CrossCursor
                property var from
                function at(event) {
                    return Qt.point(root.cut.x + Math.max(0, Math.min(root.cut.w, event.x / view.scale)), root.cut.y + Math.max(0, Math.min(root.cut.h, event.y / view.scale)));
                }
                onPressed: event => { from = at(event); root.now = null }
                onPositionChanged: event => root.now = root.mark(from, at(event))
                onReleased: { const m = root.now; root.now = null; if (m && Math.max(m.w, m.h) > 3 && (m.kind !== "cut" || Math.min(m.w, m.h) > 3)) root.done = [...root.done, m] }
                onCanceled: root.now = null
            }
            Words { anchors.centerIn: parent; visible: picture.status === Image.Error; text: "this picture cannot be read"; font.pixelSize: 22 }
        }

        Row {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 62 }
            spacing: 8
            Repeater {
                model: [["arrow", "M4 28 L27 5 M12 5 H27 V20"], ["box", "M4 6 H28 V26 H4 Z"], ["pen", "M4 28 L6 20 L22 4 L28 10 L12 26 Z M18 8 L24 14"], ["hide", "M4 9 H28 V23 H4 Z"], ["cut", "M9 2 V23 H30 M2 9 H23 V30"]]
                Tool { required property var modelData; name: modelData[0]; icon: modelData[1]; on: root.tool === name; onClicked: root.tool = name }
            }
            Item { width: 20; height: 1 }
            Repeater {
                model: root.inks
                Item {
                    required property string modelData
                    width: 44; height: 80
                    Rectangle { anchors.centerIn: parent; width: 40; height: 40; radius: root.s.radius ? 20 : 0; color: "transparent"; border { width: 2; color: root.accent } visible: Qt.colorEqual(root.ink, parent.modelData) }
                    Rectangle { anchors.centerIn: parent; width: 28; height: 28; radius: root.s.radius ? 14 : 0; color: parent.modelData; border { width: 1; color: root.c.muted } }
                    TapHandler { onTapped: root.ink = parent.modelData }
                }
            }
            Item { width: 20; height: 1 }
            Tool { name: "undo"; icon: "M11 4 L4 11 L11 18 M4 11 H20 C31 11 31 27 20 27 H12"; can: root.done.length > 0; onClicked: root.undo() }
            Tool { name: "copy"; icon: "M11 11 H28 V28 H11 Z M21 11 V4 H4 V21 H11"; can: root.ready; onClicked: root.finish(false) }
            Tool { name: "save"; icon: "M16 4 V20 M9 13 L16 20 L23 13 M4 21 V28 H28 V21"; can: root.ready; onClicked: root.finish(true) }
        }
        Words {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 24 }
            color: root.said ? root.accent : root.c.muted
            text: root.said || "a b p h c tool     1 – 5 colour     u undo     ctrl c copy     enter save     esc close"
        }
    }
}
