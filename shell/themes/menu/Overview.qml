import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Date, weather, month, the machine, the song.
Item {
    id: root
    required property var t
    readonly property var c: t.now
    readonly property real half: Math.round(width * 0.4)

    SystemClock { id: clock; precision: SystemClock.Minutes }
    Process {
        running: true
        command: ["sh", "-c", ". /etc/os-release; echo \"$NAME\"; uname -r; cut -d. -f1 /proc/uptime"]
        stdout: StdioCollector { onStreamFinished: machine.words = text.trim().split("\n") }
    }

    // date
    Display { id: day; t: root.t; x: 6; y: 6; text: Settings.date(clock.date, "ddd d MMM"); color: root.c.fg; font.pixelSize: 190 }
    Text { x: 10; y: 226; text: ["日", "月", "火", "水", "木", "金", "土"][clock.date.getDay()] + "曜日"; color: root.c.fg; font { family: "Noto Sans CJK JP"; weight: Font.Black; pixelSize: 40 } }
    Mono { t: root.t; up: true; x: 150; y: 242; width: 640; elide: Text.ElideRight; font.pixelSize: 18; color: root.c.fg
        text: Todo.next ? "next: " + Settings.date(Todo.next.when, "ddd d MMM").toLowerCase() + " " + (Todo.next.time ? Settings.time(Todo.next.when) + " " : "") + Todo.next.what : "nothing planned" }

    // weather
    Card {
        id: sky
        readonly property var now: Weather.now?.current ?? null
        t: root.t
        on: !!now
        z: 1            // the towns lie over what is below
        x: parent.width - width; width: 470; height: 300
        text: "weather"
        Display { visible: sky.now; t: root.t; x: 28; y: 58; text: sky.now ? Math.round(sky.now.temperature_2m) + "°" : ""; color: sky.ink; font.pixelSize: 170 }
        Mono { visible: sky.now; t: root.t; up: true; x: 32; y: 244; text: sky.now ? Weather.text.replace(/^\S+ /, "") : ""; width: 420; elide: Text.ElideRight; color: sky.ink; font.bold: true }
        Display { visible: !sky.now; t: root.t; x: 28; y: 92; text: Weather.place ? "asking" : "no town"; color: root.c.fg; font.pixelSize: 92 }
        Mono { visible: !sky.now; t: root.t; up: true; x: 32; y: 210; text: Weather.place ? "no answer from open-meteo yet" : ""; color: root.c.muted; font.pixelSize: 16 }
        Slant { visible: !Weather.place; lean: -0.2126; x: 32; y: 206; width: 380; height: town.height; Town { id: town; width: parent.width; t: root.t; size: 18 } }
    }

    // month
    Card {
        t: root.t
        y: 336; width: root.half; height: 470
        text: "month"
        note: month.name
        Slant {
            lean: -0.2126
            x: 60; y: 76
            width: parent.width - 120; height: 350
            Month { id: month; t: root.t; width: parent.width; row: 50 }
        }
    }

    // what it does
    Card {
        id: load
        t: root.t
        x: root.half + 36; y: 336; width: parent.width - x; height: 470
        text: "resources"
        note: "now"
        Column {
            x: 32; y: 70
            Repeater {
                model: [
                    { name: "cpu", part: (Stats.cpu || 0) / 100, text: Math.round(Stats.cpu || 0) + "%", note: isNaN(Stats.cpuHeat) ? "" : Math.round(Stats.cpuHeat) + "°" },
                    { name: "gpu", part: Stats.gpu / 100, text: Math.round(Stats.gpu) + "%", note: isNaN(Stats.gpuHeat) ? "" : Math.round(Stats.gpuHeat) + "°" },
                    { name: "mem", part: Stats.memory / Stats.memoryAll, text: Stats.memory.toFixed(1), note: "of " + Math.round(Stats.memoryAll) + " gb" },
                    { name: "disk", part: Stats.disk / Stats.diskAll, text: Math.round(Stats.disk), note: "of " + Math.round(Stats.diskAll) + " gb" }].filter(row => !isNaN(row.part))
                Item {
                    id: row
                    required property var modelData
                    width: load.width - 64; height: 94
                    Display { t: root.t; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.name; color: root.c.fg; font.pixelSize: 52 }
                    Track { lean: 0; t: root.t; anchors { left: parent.left; leftMargin: 124; right: parent.right; rightMargin: 230; verticalCenter: parent.verticalCenter } height: 40; count: 24; fixed: true; value: row.modelData.part }
                    Display { t: root.t; anchors { right: parent.right; rightMargin: 104; verticalCenter: parent.verticalCenter } text: row.modelData.text; color: root.c.fg; font.pixelSize: 52 }
                    Mono { t: root.t; up: true; anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: 94; align: Text.AlignRight; text: row.modelData.note; color: root.c.fg; font.pixelSize: row.modelData.note.length > 4 ? 14 : 18 }
                }
            }
        }
    }

    // the song
    Song { t: root.t; y: 842; width: parent.width - root.half - 36; height: 380 }

    // the machine
    Card {
        id: machine
        property var words: []
        readonly property int minutes: Math.floor((words[2] ?? 0) / 60)
        t: root.t
        x: parent.width - width; y: 842; width: root.half; height: 380
        text: "system"
        Display { t: root.t; x: 32; y: 66; width: parent.width - 60; height: 84; fontSizeMode: Text.HorizontalFit; text: machine.words[0] ?? ""; color: root.c.fg; font.pixelSize: 84 }
        Column {
            x: 32; y: 176
            spacing: 14
            Repeater {
                model: [["kernel", machine.words[1] ?? ""], ["up", (machine.minutes >= 60 ? Math.floor(machine.minutes / 60) + " h " : "") + machine.minutes % 60 + " min"],
                        ["windows", Windows.teams.reduce((n, team) => n + team.windows.length, 0) + " in " + Windows.teams.filter(team => team.windows.length).length + (Windows.teams.filter(team => team.windows.length).length === 1 ? " team" : " teams")],
                        ["net", Net.online ? "↓ " + Net.rate + " mb/s" : "off"], ...(Updates.state === "known" ? [["updates", Updates.list.length || "none"]] : [])]
                Mono { required property var modelData; t: root.t; up: true; width: machine.width - 70; elide: Text.ElideRight; font.pixelSize: 16; text: modelData[0].padEnd(9) + modelData[1] }
            }
        }
    }
}
