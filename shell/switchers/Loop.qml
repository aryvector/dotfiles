import QtQuick
import QtQuick.Shapes
import Quickshell
import qs.core
import qs.services

// Loop line: the themes are the stations of a ring. The chosen one has the name board and the large picture.
Item {
    id: root
    readonly property var t: Switch.t
    readonly property int count: Switch.themes.length
    readonly property int here: Switch.themes.findIndex(t => t.id === Themes.now.theme)
    readonly property int there: Switch.themes.findIndex(t => t.id === root.t.id)

    // ---- the ring: a rectangle of 1440 x 660 with corners of 80. `spot` is a place on it, clockwise from the top left.
    readonly property var sides: [
        { x: 640, y: 400, dx: 1, dy: 0, length: 1280 }, { x: 2000, y: 480, dx: 0, dy: 1, length: 500 },
        { x: 1920, y: 1060, dx: -1, dy: 0, length: 1280 }, { x: 560, y: 980, dx: 0, dy: -1, length: 500 }
    ]
    readonly property real corner: Math.PI * 40
    readonly property real around: 3560 + 4 * corner
    function spot(s, inside) {
        s = (s + around) % around;
        for (const { x, y, dx, dy, length } of sides) {
            const nx = -dy, ny = dx;      // inwards
            if (s <= length) return { x: x + dx * s + nx * inside, y: y + dy * s + ny * inside, turn: Math.atan2(dy, dx) * 180 / Math.PI };
            s -= length;
            if (s <= corner) {
                const a = s / 80, r = 80 - inside;
                return { x: x + dx * length + nx * 80 + r * (dx * Math.sin(a) - nx * Math.cos(a)), y: y + dy * length + ny * 80 + r * (dy * Math.sin(a) - ny * Math.cos(a)), turn: (Math.atan2(dy, dx) + a) * 180 / Math.PI };
            }
            s -= corner;
        }
    }
    // shortcut: fourteen stations fit; with more the ring needs a second one.
    readonly property var stations: {
        const top = count > 12 ? 5 : count > 10 ? 4 : 3, right = count > 8 ? 2 : 1, bottom = Math.min(count - top - right, count > 13 ? 5 : count > 10 ? 4 : 3);
        const all = [];
        let before = 0;
        [top, right, bottom, count - top - right - bottom].forEach((n, side) => {
            const long = side % 2 === 0, gap = long ? [0, 480, 480, 480, 380, 304][n] : 330;
            for (let i = 0; i < n; i++) all.push({ side, wide: long ? Math.min(352, gap - 28) : 352, at: before + sides[side].length / 2 + (i - (n - 1) / 2) * gap });
            before += sides[side].length + corner;
        });
        return all;
    }
    readonly property int ahead: (there - here + count) % count
    readonly property bool forward: ahead <= count - ahead
    readonly property int stops: forward ? ahead : count - ahead

    Item {
        width: 2560; height: 1440
        anchors.horizontalCenter: parent.horizontalCenter
        scale: Math.min(1, root.width / width)

        // ---- the strip above the door
        Item {
            width: parent.width; height: 80
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#2a2a2a" }
            Row {
                x: 60; height: 80
                spacing: 22
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 46; height: 46; radius: 23
                    color: "transparent"
                    border { width: 7; color: "#c6ff00" }
                    Mono { anchors.centerIn: parent; text: Quickshell.env("USER").slice(0, 1).toUpperCase(); color: "#e8e6df"; font { pixelSize: 18; bold: true } }
                }
                Sign { anchors.verticalCenter: parent.verticalCenter; text: Switch.level === "themes" ? Quickshell.env("USER") + " loop line" : Switch.number(root.t) + " " + root.t.name; font.pixelSize: 26 }
                Sign { anchors.verticalCenter: parent.verticalCenter; text: Switch.level === "themes" ? "環状線" : root.t.kanji ?? ""; color: "#8a8a8a"; font { pixelSize: 20; weight: Font.Medium } }
                Sign { visible: Switch.level !== "themes"; anchors.verticalCenter: parent.verticalCenter; text: Switch.level === "pictures" ? "exits 出口" : "transfers のりかえ"; font { pixelSize: 20; weight: Font.Medium } }
            }
            Mono {
                anchors { right: time.left; rightMargin: 22; verticalCenter: parent.verticalCenter }
                font.pixelSize: 16
                textFormat: Text.StyledText
                readonly property var next: Switch.entry.saved?.name ?? root.t.name
                color: Switch.note ? "#c6ff00" : "#8a8a8a"
                text: Switch.note.replace(/</g, "&lt;") || (Switch.level === "pictures" ? `${Switch.pictures.length - 1} pictures at this station`
                    : Switch.level === "mix" ? `the straight line is ${root.t.name} as it comes &nbsp;·&nbsp; <font color="#e8e6df"><b>${Switch.foreign || "no"} transfer${Switch.foreign === 1 ? "" : "s"}</b></font> on this ticket`
                    : `now at <font color="#e8e6df"><b>${Switch.number(Switch.themes[root.here])} ${Switch.themes[root.here].name}</b></font>` + (Switch.sel === root.here ? "" : ` &nbsp;·&nbsp; next <font color="#c6ff00"><b>${Switch.number(root.t)} ${next.replace(/</g, "&lt;")}</b></font>`))
            }
            Mono { id: time; anchors { right: parent.right; rightMargin: 60; verticalCenter: parent.verticalCenter } text: Qt.formatTime(clock.date, "hh:mm"); color: "#e8e6df"; font { pixelSize: 26; bold: true } }
        }
        SystemClock { id: clock; precision: SystemClock.Minutes }

        Loader { active: Switch.level === "themes"; sourceComponent: ring }
        Loader { active: Switch.level === "pictures"; sourceComponent: LoopPictures { width: 2560; height: 1440 } }
        Loader { active: Switch.level === "mix"; sourceComponent: LoopMix { width: 2560; height: 1440 } }

        // ---- the keys
        Row {
            x: 60; y: 1386
            spacing: 34
            Cap { visible: Switch.level === "themes"; keys: ["←", "→"]; says: "ride the ring" }
            Cap { visible: Switch.level === "pictures"; keys: ["←", "→", "↑", "↓"]; says: "walk to an exit" }
            Cap { visible: Switch.level === "mix"; keys: ["↑", "↓"]; says: "a row" }
            Cap { visible: Switch.level === "mix"; keys: ["←", "→"]; says: "take it from another station" }
            Cap { visible: Switch.level === "mix" && Switch.part === "widgets"; keys: ["space"]; says: "switch a chip"; onClicked: Switch.toggle(root.t.widgets[Switch.chip]) }
            Cap { visible: Switch.level === "mix"; keys: ["backspace"]; says: "its own again"; onClicked: Switch.take(Switch.part, "") }
            Cap { visible: Switch.level === "mix"; keys: ["shift", "backspace"]; says: "the straight line"; onClicked: Switch.ownAgain() }
            Cap { visible: Switch.level === "mix"; keys: ["s"]; says: "keep as a ticket"; onClicked: Switch.nameIt() }
            Cap { visible: Switch.level === "themes"; keys: ["1", "1234567890-"[Math.min(11, Switch.entries.length) - 1]]; between: "to"; says: "straight there" }
            Cap { keys: ["enter"]; says: Switch.level === "pictures" ? "take it" : "go"; onClicked: Switch.apply(false) }
            Cap { visible: Switch.level === "themes"; keys: ["↓"]; says: "exits: its wallpapers"; onClicked: Switch.enter("pictures") }
            Cap { visible: Switch.level === "themes" && !Switch.entry.saved; keys: ["r"]; says: "mystery train"; onClicked: Switch.other("random") }
            Cap { visible: Switch.level === "themes" && !!Switch.entry.saved; keys: ["delete"]; says: "tear up this ticket" }
            Cap { visible: Switch.level === "pictures"; keys: ["+"]; says: "add a picture: opens the folder"; onClicked: Switch.add() }
            Cap { visible: Switch.level === "pictures"; keys: ["s"]; says: "a new exit every 30 min: " + (Switch.draft.rotate ? "on" : "off") }
            Cap { visible: Switch.level === "pictures"; keys: ["backspace"]; says: "back to the ring"; onClicked: Switch.back() }
            Cap { keys: ["esc"]; says: Switch.level === "mix" ? "back to the ring" : "stay"; onClicked: Switch.level === "mix" ? Switch.back() : Switch.close() }
        }
        Row {
            anchors { right: parent.right; rightMargin: 60 }
            y: 1386
            spacing: 34
            Cap { keys: ["tab"]; says: "another face" }
            Cap { visible: Switch.level === "themes"; keys: ["m"]; says: "mix"; onClicked: Switch.enter("mix") }
        }
    }

    Component {
        id: ring
        Item {
            width: 2560; height: 1440
            Rectangle { x: 554; y: 394; width: 1452; height: 672; radius: 86; color: "transparent"; border { width: 12; color: "#c6ff00" } }
            // The way from here to the chosen station, on an inner track.
            Shape {
                visible: root.stops > 0
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    id: way
                    readonly property real from: root.stations[root.here].at
                    readonly property real reach: { const d = (root.stations[root.there].at - from + root.around) % root.around; return root.forward ? d : d - root.around }
                    strokeColor: "#e8e6df"; strokeWidth: 4; fillColor: "transparent"
                    strokeStyle: ShapePath.DashLine; dashPattern: [3.5, 2]
                    PathPolyline {
                        path: {
                            const length = Math.max(0, Math.abs(way.reach) - 40), n = Math.ceil(length / 12), points = [];
                            for (let i = 0; i <= n; i++) { const p = root.spot(way.from + Math.sign(way.reach) * length * i / Math.max(1, n), 24); points.push(Qt.point(p.x, p.y)) }
                            return points;
                        }
                    }
                }
            }
            Shape {
                readonly property var tip: root.spot(way.from + way.reach - Math.sign(way.reach) * 14, 24)
                visible: root.stops > 0
                x: tip.x; y: tip.y
                rotation: tip.turn + (way.reach < 0 ? 180 : 0)
                transformOrigin: Item.TopLeft
                preferredRendererType: Shape.CurveRenderer
                ShapePath { fillColor: "#e8e6df"; strokeWidth: -1; startX: 0; startY: 0; PathLine { x: -26; y: -14 } PathLine { x: -26; y: 14 } }
            }
            Repeater {
                model: Switch.themes
                Item {
                    id: station
                    required property var modelData
                    required property int index
                    readonly property var place: root.stations[index]
                    readonly property var dot: root.spot(place.at, 0)
                    readonly property bool on: index === root.there
                    readonly property bool now: index === root.here
                    readonly property bool coming: modelData.status === "coming"
                    readonly property bool under: place.side === 2       // the name stands above the picture
                    readonly property var kept: Switch.entries.map((entry, i) => ({ entry, i })).filter(({ entry }) => entry.saved?.of === modelData.id)

                    Rectangle {
                        visible: !station.now
                        x: station.dot.x - width / 2; y: station.dot.y - height / 2
                        width: station.on ? 58 : 31; height: width; radius: width / 2
                        color: "#0e0e0e"
                        border { width: station.on ? 4 : 5; color: station.on ? "#c6ff00" : station.coming ? "#8a8a8a" : "#e8e6df" }
                        Rectangle { visible: station.on; anchors.centerIn: parent; width: 38; height: 38; radius: 19; color: "#c6ff00" }
                    }
                    // The train stands at the station you are in.
                    Rectangle {
                        visible: station.now
                        x: station.dot.x - 44; y: station.dot.y - 16
                        width: 88; height: 32
                        rotation: station.dot.turn
                        color: "#e8e6df"
                        border { width: 4; color: "#0e0e0e" }
                        Row { x: 10; y: 8; spacing: 6; Repeater { model: 4; Rectangle { width: 14; height: 10; color: "#0e0e0e" } } }
                    }

                    Item {
                        width: station.place.wide; height: 52 + picture.height
                        x: [station.dot.x - width / 2, 2064, station.dot.x - width / 2, 496 - width][station.place.side]
                        y: [358 - height, station.dot.y - picture.height / 2, 1084, station.dot.y - picture.height / 2][station.place.side]
                        Rectangle {
                            id: picture
                            y: station.under ? 52 : 0
                            width: parent.width; height: Math.round(width * 9 / 16)
                            color: station.modelData.dark?.bg ?? "#151515"
                            border { width: 1; color: "#2a2a2a" }
                            Image { anchors { fill: parent; margins: 1 } source: Switch.still(station.modelData.id).url; sourceSize.width: 704; asynchronous: true; cache: false; opacity: station.coming && !station.on ? 0.62 : 1 }
                            Rectangle { anchors { fill: parent; margins: -4 } visible: station.on && !Switch.entry.saved; color: "transparent"; border { width: 4; color: "#c6ff00" } }
                            // A kept ticket is a stub at its station.
                            Row {
                                anchors { right: parent.right; bottom: parent.bottom; margins: 6 }
                                spacing: 4
                                Repeater {
                                    model: station.kept.slice(0, 4)
                                    Rectangle {
                                        id: stub
                                        required property var modelData
                                        readonly property bool on: modelData.i === Switch.sel
                                        width: Math.min(150, called.implicitWidth + 16); height: 26
                                        color: on ? "#c6ff00" : "#e8e6df"
                                        border { width: on ? 2 : 0; color: "#0e0e0e" }
                                        Mono { id: called; anchors.centerIn: parent; width: Math.min(implicitWidth, 134); elide: Text.ElideRight; text: stub.modelData.entry.saved.name; color: "#0e0e0e"; font { pixelSize: 14; bold: true } }
                                        TapHandler { onTapped: Switch.choose(stub.modelData.i); onDoubleTapped: Switch.apply(false) }
                                    }
                                }
                            }
                        }
                        Item {
                            y: station.under ? 0 : picture.height
                            width: parent.width; height: 52
                            Rectangle {
                                id: plate
                                anchors.verticalCenter: parent.verticalCenter
                                width: 34; height: 30
                                color: station.on ? "#c6ff00" : "transparent"
                                border { width: 2; color: station.on ? "#c6ff00" : station.coming ? "#8a8a8a" : "#e8e6df" }
                                Mono { anchors.centerIn: parent; text: Switch.number(station.modelData); color: station.on ? "#0e0e0e" : station.coming ? "#8a8a8a" : "#e8e6df"; font.bold: true }
                            }
                            Sign { id: name; anchors { left: plate.right; leftMargin: 10; verticalCenter: parent.verticalCenter } text: station.modelData.name; color: station.coming && !station.on ? "#8a8a8a" : "#e8e6df"; font.pixelSize: 24 }
                            Sign { visible: x + width < says.x - 8; anchors { left: name.right; leftMargin: 10; verticalCenter: parent.verticalCenter } text: station.modelData.kanji ?? ""; color: "#8a8a8a"; font { pixelSize: 16; weight: Font.Medium } }
                            Mono { id: says; anchors { right: parent.right; verticalCenter: parent.verticalCenter } font.pixelSize: 14; color: station.coming ? "#8a8a8a" : "#c6ff00"; text: station.now ? "here" : station.coming ? "coming" : station.on ? "next" : "" }
                        }
                        TapHandler { onTapped: Switch.choose(station.index); onDoubleTapped: { Switch.choose(station.index); Switch.apply(false) } }
                    }
                }
            }

            // ---- inside the ring: the chosen desktop, its name board and what comes with it
            Rectangle {
                x: 620; y: 440
                width: 960; height: 540
                color: root.t.dark?.bg ?? "#151515"
                border { width: 1; color: "#2a2a2a" }
                Image { anchors { fill: parent; margins: 1 } source: Switch.still(root.t.id).url; sourceSize.width: 1280; asynchronous: true; cache: false }
            }
            Row {
                x: 620; y: 992
                spacing: 12
                Mono { height: 24; verticalAlignment: Text.AlignVCenter; font.pixelSize: 14; text: (!Switch.built ? "a drawing, it is not built yet" : Switch.still(root.t.id).when ? `picture from the last time ${root.t.name} ran, ${Switch.still(root.t.id).when}` : "your own picture is taken when this desktop is empty") + "  ·" }
                Cap { keys: ["space"]; says: "hold to see it full screen" }
            }
            Rectangle {
                x: 1612; y: 440
                width: 338; height: 196
                color: "#e8e6df"
                Rectangle {
                    x: 258; y: 16
                    width: 64; height: 64; radius: 8
                    color: "transparent"
                    border { width: 6; color: "#0e0e0e" }
                    Mono { anchors.horizontalCenter: parent.horizontalCenter; y: 9; text: Quickshell.env("USER").slice(0, 2).toUpperCase(); color: "#0e0e0e"; font { pixelSize: 14; bold: true } }
                    Mono { anchors.horizontalCenter: parent.horizontalCenter; y: 23; text: Switch.number(root.t); color: "#0e0e0e"; font { pixelSize: 26; bold: true } }
                }
                Sign { x: 20; y: 14; width: 226; height: 80; verticalAlignment: Text.AlignVCenter; text: Switch.entry.saved?.name ?? root.t.name; color: "#0e0e0e"; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 24; elide: Text.ElideRight; font { pixelSize: 64; weight: Font.Black; letterSpacing: -1 } }
                Sign { x: 22; y: 98; width: 300; elide: Text.ElideRight; text: Switch.entry.saved ? Switch.made(Switch.entry.saved) : root.t.kanji ?? ""; color: "#0e0e0e"; font { pixelSize: 20; weight: Font.Medium } }
                Rectangle { y: 146; width: parent.width; height: 6; color: "#0e0e0e" }
                Rectangle {
                    y: 152
                    width: parent.width; height: 44
                    color: "#c6ff00"
                    function neighbour(by) { const t = Switch.themes[(root.there + by + root.count) % root.count]; return Switch.number(t) + " " + t.name }
                    Sign { x: 14; anchors.verticalCenter: parent.verticalCenter; text: "◀ " + parent.neighbour(-1); color: "#0e0e0e"; font.pixelSize: 15 }
                    Sign { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: parent.neighbour(1) + " ▶"; color: "#0e0e0e"; font.pixelSize: 15 }
                }
            }
            Column {
                x: 1612; y: 662
                width: 338
                Mono { text: "// on arrival"; font.pixelSize: 14; bottomPadding: 10 }
                Dashes { width: parent.width }
                Item { width: 1; height: 14 }
                Repeater {
                    model: [
                        ["changes", Switch.brings(root.t)],
                        ["wallpaper", Switch.pictureOf(root.t.id).replace(/\.[^.]+$/, "").replace(/[-_]+/g, " ") || "none"],
                        ["stays", "your windows, workspaces and keys"],
                        ["ride", !Switch.built ? "no train stops here yet" : !root.stops ? "you are here" : `${root.stops} stop${root.stops > 1 ? "s" : ""} ${root.forward ? "on 外回り" : "back 内回り"}, ${({ full: "0.9 s", less: "0.3 s", none: "no train, a cut" })[Switch.draft.motion]}`]
                    ]
                    Row {
                        required property var modelData
                        bottomPadding: 10
                        Mono { width: 92; text: parent.modelData[0]; lineHeightMode: Text.FixedHeight; lineHeight: 24 }
                        Mono { width: 246; wrapMode: Text.Wrap; maximumLineCount: 5; elide: Text.ElideRight; text: parent.modelData[1]; color: "#e8e6df"; lineHeightMode: Text.FixedHeight; lineHeight: 24 }
                    }
                }
            }
        }
    }
}
