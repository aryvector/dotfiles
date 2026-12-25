import QtQuick
import qs.core
import qs.services
import "Words.js" as Words
import Quickshell

// What the tall band says: the song with its bar code, the weather, the list, the machine. All of it real; what is not
// known is left out.
Row {
    id: root
    required property var t
    readonly property color ink: t.dark.onObi
    readonly property var columns: ["music", "weather", "todo", "machine"].filter(name => Look.shows(name))
    readonly property real first: Look.shows("music") ? columns.length > 1 ? 0.448 * width : width : 0
    readonly property real rest: (width - first) / Math.max(1, columns.length - (first ? 1 : 0))

    component Blurb: Item {
        property string name
        property string side
        readonly property bool leads: root.columns[0] === name
        readonly property real pad: leads ? 0 : 32
        readonly property real inner: width - pad - (root.columns[root.columns.length - 1] === name ? 0 : 32)
        visible: Look.shows(name)
        width: name === "music" ? root.first : root.rest
        height: root.height
        property string title
        Rectangle { visible: !parent.leads; width: 1; height: parent.height; color: root.ink }
        Mono { t: root.t; x: parent.pad; y: 22; height: 24; verticalAlignment: Text.AlignVCenter; id: over; text: "// " + parent.title; color: root.ink; font { pixelSize: 16; letterSpacing: 1.3 } }
        Mono { t: root.t; x: parent.pad + parent.inner - width; width: Math.min(implicitWidth, parent.inner - over.implicitWidth - 24); y: 22; height: 24; verticalAlignment: Text.AlignVCenter; text: parent.side; color: root.ink; font.pixelSize: 16 }
    }

    Blurb {
        id: play
        name: "music"; title: !Media.player ? "now playing" : Media.playing ? "now playing" : "paused"
        readonly property bool long: code.visible
        Serif {
            t: root.t
            x: play.pad; y: 62
            width: play.inner - (play.long ? 480 : 0)
            text: Media.title || "Nothing playing"
            color: root.ink
            font { pixelSize: Media.title ? 60 : 44; italic: true }
            fontSizeMode: Text.HorizontalFit; minimumPixelSize: 38
            verticalAlignment: Text.AlignVCenter
            height: font.pixelSize * 1.15
        }
        Row {
            x: play.pad; y: 146
            spacing: 18
            visible: !!Media.player
            component Knob: Picto {
                id: knob
                signal clicked
                width: 20; height: 20; field: 20; solid: true; color: root.ink
                MouseArea { anchors { fill: parent; margins: -9 } onClicked: knob.clicked() }
            }
            Knob { path: "M3 3h2.500v14H3zM17 3v14L6.500 10z"; opacity: Media.player?.canGoPrevious ? 1 : 0.35; onClicked: Media.player.previous() }
            Knob { path: Media.playing ? "M4 3h4v14H4zM12 3h4v14h-4z" : "M4 3v14l13-7z"; onClicked: Media.player.togglePlaying() }
            Knob { path: "M14.500 3H17v14h-2.500zM3 3v14l10.500-7z"; opacity: Media.player?.canGoNext ? 1 : 0.35; onClicked: Media.player.next() }
            Mono {
                t: root.t
                width: Math.min(implicitWidth, play.inner - (play.long ? 480 : 0) - 116)
                text: [Media.player?.trackArtist, Media.player?.trackAlbum].filter(s => s).join(" · ").replace(/\s+/g, " ").toLowerCase() || Media.player?.identity || ""
                color: root.ink
            }
        }
        Mono { t: root.t; visible: !Media.player; x: play.pad; y: 146; text: "the bar code is today’s date"; color: root.ink }
        // The date as a real bar code (Code 39). While a song plays its bars are as high as the last two seconds were loud.
        Item {
            id: code
            visible: play.width > 900
            x: play.width - 40 - width; y: 30
            width: 417; height: 150
            Repeater {
                model: Words.bars(Qt.formatDate(clock.date, "yyyyMMdd"))
                Rectangle {
                    required property var modelData
                    required property int index
                    x: modelData[0]
                    width: modelData[1]
                    height: Media.playing ? Math.round(6 + 106 * Math.pow(Media.peaks[Math.floor(index * 24 / 50)], 2)) : 112
                    y: 112 - height
                    color: root.ink
                }
            }
            Mono { t: root.t; y: 122; text: Media.time ? Media.time.split(" / ")[0] : Qt.formatDate(clock.date, "yyyy"); color: root.ink; font { pixelSize: 16; letterSpacing: 5 } }
            Mono { t: root.t; anchors.right: parent.right; y: 122; text: Media.time ? Media.time.split(" / ")[1] ?? "" : Qt.formatDate(clock.date, "MM dd"); color: root.ink; font { pixelSize: 16; letterSpacing: 5 } }
        }
    }
    Blurb {
        id: wx
        name: "weather"; title: "outside"; side: Weather.town
        readonly property var now: Weather.now?.current ?? null
        Serif { id: degrees; t: root.t; x: wx.pad; y: 52; visible: wx.now; text: wx.now ? Math.round(wx.now.temperature_2m) + "°" : ""; color: root.ink; font.pixelSize: 84 }
        Serif {
            t: root.t
            anchors { left: degrees.right; leftMargin: 18; baseline: degrees.baseline }
            visible: wx.now
            width: wx.inner - degrees.width - 18
            text: wx.now ? Weather.name(wx.now.weather_code) : ""
            color: root.ink
            font { pixelSize: 30; italic: true }
        }
        Repeater {
            // "4° clear · wind 12 km/h · sunset 16:12": the first is above in large type, the last makes room for the next days.
            readonly property var told: Weather.text.split(" · ")
            model: wx.now ? [told[1] + (Weather.feels ? " · feels " + Weather.feels : ""), Weather.days.slice(0, 2).map(day => `${day.at} ${day.warm} ${day.name}`).join(" · ") || (told[2] ?? "")] : []
            Mono { required property string modelData; required property int index; t: root.t; x: wx.pad; y: 144 + 26 * index; width: wx.inner; text: modelData; color: root.ink; font.pixelSize: 17 }
        }
        Serif { t: root.t; visible: !wx.now; x: wx.pad; y: 62; width: wx.inner; text: Weather.place ? "No weather yet" : "And outside?"; color: root.ink; font { pixelSize: 30; italic: true } }
        Mono { t: root.t; visible: !wx.now; x: wx.pad; y: 146; width: wx.inner; text: Weather.place ? "trying again soon" : "set a town ›"; color: root.ink; font { pixelSize: 17; underline: setTown.containsMouse } }
        MouseArea { id: setTown; anchors.fill: parent; enabled: !Weather.place; hoverEnabled: enabled; onClicked: Settings.show("weather") }
    }
    Blurb {
        id: list
        name: "todo"; title: "to do"
        side: Todo.done.length ? Todo.done.length + " of " + (Todo.done.length + Todo.tasks.length) : Todo.tasks.length ? Todo.tasks.length + " open" : ""
        // What is done stands first and struck out, as far as the open ones leave a line.
        readonly property var open: Look.shows("plan") ? Todo.rest : Todo.tasks       // the next one stands under the clock
        readonly property var done: Todo.all.filter(task => task.done).slice(0, Math.max(0, Math.min(2, 3 - open.length)))
        Repeater {
            model: [...list.done, ...list.open].slice(0, 3)
            Item {
                required property var modelData
                required property int index
                x: list.pad; y: 60 + 42 * index
                width: list.inner; height: 42
                opacity: modelData.done ? 0.62 : 1
                Rectangle { y: 13; width: 16; height: 16; color: parent.modelData.done ? root.ink : "transparent"; border { width: 1.5; color: root.ink } }
                Serif { t: root.t; x: 30; y: 8; width: parent.width - 30; height: 32; text: parent.modelData.what; color: root.ink; font { pixelSize: 25; strikeout: parent.modelData.done } }
                MouseArea { anchors.fill: parent; onClicked: parent.modelData.done ? Todo.untick(parent.modelData) : Todo.tick(parent.modelData) }
            }
        }
        Serif { t: root.t; visible: !list.open.length && !list.done.length; x: list.pad; y: 62; width: list.inner; text: "Nothing left to do"; color: root.ink; font { pixelSize: 30; italic: true } }
        Mono { t: root.t; visible: !list.open.length && !list.done.length; x: list.pad; y: 146; width: list.inner; text: "the jacket has the whole list"; color: root.ink; font.pixelSize: 17 }
    }
    Blurb {
        id: sys
        name: "machine"; title: "machine"
        Repeater {
            id: rows
            readonly property var rows: [
                ["cpu", Stats.cpu / 100, Math.round(Stats.cpu) + "%", isNaN(Stats.cpuHeat) ? "" : Math.round(Stats.cpuHeat) + "°"],
                ["gpu", Stats.gpu / 100, Math.round(Stats.gpu) + "%", isNaN(Stats.gpuHeat) ? "" : Math.round(Stats.gpuHeat) + "°"],
                ["mem", Stats.memory / Stats.memoryAll, Stats.memory.toFixed(1) + " / " + Math.floor(Stats.memoryAll) + " gb", null],
                ["net", NaN, Net.online ? "↓ " + Net.rate + " · ↑ " + Net.up + " mb/s" : "off", null]
            ].filter(row => row[0] === "net" ? Net.cards.length : !isNaN(row[1]))
            model: rows.rows.length      // a number: a meter stays while its words change
            Item {
                readonly property var modelData: rows.rows[index] ?? rows.rows[0]
                required property int index
                x: sys.pad; y: 57 + 34 * index
                width: sys.inner; height: 34
                Mono { t: root.t; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData[0]; color: root.ink }
                Rectangle {
                    visible: !isNaN(parent.modelData[1]) && parent.width > 330
                    x: Math.min(parent.width - 280, 110); anchors.verticalCenter: parent.verticalCenter
                    width: 90; height: 6
                    color: "transparent"; border { width: 1; color: root.ink }
                    Rectangle { height: 6; width: 90 * Math.min(1, Math.max(0, parent.parent.modelData[1] || 0)); color: root.ink }
                }
                Mono { t: root.t; anchors { right: parent.right; rightMargin: parent.modelData[3] === null ? 0 : 70; verticalCenter: parent.verticalCenter } text: parent.modelData[2]; color: root.ink }
                Mono { t: root.t; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: parent.modelData[3] ?? ""; color: root.ink }
                Dashes { visible: parent.index < rows.count - 1; y: 33; width: parent.width; color: root.ink }
            }
        }
    }
    SystemClock { id: clock; precision: SystemClock.Hours }
}
