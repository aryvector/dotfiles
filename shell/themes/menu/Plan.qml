import QtQuick
import Quickshell
import qs.services

// What is outside in the next hours and days, the month, and what there is to do.
Item {
    id: root
    required property var t
    readonly property var c: t.now
    readonly property real half: Math.round(width * 0.42)
    signal done
    function add() { jobs.add() }
    function turn(by) { month.turn += by }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    Card {
        id: sky
        readonly property var now: Weather.now?.current ?? null
        t: root.t
        z: 1            // the towns lie over what is below
        width: parent.width; height: 316
        text: "outside"
        note: Weather.town.toLowerCase()
        Display { visible: !!sky.now; t: root.t; x: 28; y: 62; text: sky.now ? Math.round(sky.now.temperature_2m) + "°" : ""; color: root.c.fg; font.pixelSize: 180 }
        Mono { visible: !!sky.now; t: root.t; up: true; x: 32; y: 262; width: 420; elide: Text.ElideRight; text: Weather.text.replace(/^\S+ /, ""); color: root.c.muted; font.pixelSize: 16 }
        Repeater {
            model: sky.now ? [Weather.hours, Weather.days] : []
            Row {
                id: strip
                required property var modelData
                required property int index
                x: 480; y: 62 + 122 * index
                Repeater {
                    model: strip.modelData
                    Item {
                        required property var modelData
                        width: (sky.width - 510) / strip.modelData.length; height: 110
                        Mono { t: root.t; up: true; text: modelData.at; color: root.c.muted; font.pixelSize: 16 }
                        Display { id: warm; t: root.t; y: 24; text: modelData.warm; color: root.c.fg; font.pixelSize: 44 }
                        Display { visible: !!modelData.cold; t: root.t; anchors { left: warm.right; leftMargin: 10 } y: 38; text: modelData.cold ?? ""; color: root.c.muted; font.pixelSize: 28 }
                        Mono { t: root.t; up: true; y: 76; width: parent.width - 10; elide: Text.ElideRight; text: modelData.name; color: root.c.muted }
                    }
                }
            }
        }
        Display { visible: !sky.now; t: root.t; x: 28; y: 88; text: Weather.place ? "asking" : "no town"; color: root.c.fg; font.pixelSize: 110 }
        Mono { visible: !sky.now && !!Weather.place; t: root.t; up: true; x: 32; y: 230; text: "no answer from open-meteo yet"; color: root.c.muted; font.pixelSize: 16 }
        Slant { visible: !Weather.place; lean: -0.2126; x: 32; y: 224; width: 440; height: town.height; Town { id: town; width: parent.width; t: root.t; size: 18 } }
    }

    Card {
        t: root.t
        y: 352; width: root.half; height: 598
        text: "month"
        note: month.plan || month.name
        Slant {
            lean: -0.2126
            x: 60; y: 66
            width: parent.width - 120; height: 434
            Month { id: month; t: root.t; width: parent.width; row: 62; size: 22 }
        }
        Row {
            anchors { right: parent.right; rightMargin: 34; bottom: parent.bottom; bottomMargin: 26 }
            spacing: 12
            Press { visible: month.turn; lean: 0; t: root.t; text: "this month"; onClicked: month.turn = 0 }
            Press { lean: 0; t: root.t; text: "‹"; onClicked: month.turn-- }
            Press { lean: 0; t: root.t; text: "›"; onClicked: month.turn++ }
        }
    }

    Card {
        id: next
        t: root.t
        on: !!Todo.next
        y: 986; width: root.half; height: 264
        text: "next"
        Display {
            t: root.t
            x: 32; y: 62
            width: parent.width - 60; height: 130
            elide: Text.ElideRight
            text: Todo.next?.what ?? "nothing planned"
            color: next.ink
            font.pixelSize: Math.max(48, Math.min(104, 1100 / text.length))
        }
        Mono { t: root.t; up: true; x: 32; y: 206; width: parent.width - 60; elide: Text.ElideRight; text: Todo.next ? jobs.when(Todo.next) : "write a day before a thing to do: fri 9:30 dentist"; color: next.ink; font { pixelSize: 20; bold: !!Todo.next } }
    }

    Card {
        t: root.t
        x: root.half + 36; y: 352; width: parent.width - x; height: 898
        text: "to do"
        note: Todo.tasks.length ? Todo.tasks.length + " left" : ""
        Jobs { id: jobs; x: 32; y: 64; width: parent.width - 64; height: parent.height - y - 20; t: root.t; onDone: root.done() }
    }
}
