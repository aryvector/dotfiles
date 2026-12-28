import QtQuick
import qs.services

// Where the sound goes and where it comes from.
Column {
    id: root
    required property var t
    required property var c
    spacing: 8
    component Ends: Field {
        id: ends
        property var all: []
        property var used: null
        property string what
        visible: all.length > 0
        c: root.c
        width: root.width; height: rows.height + 8
        Column {
            id: rows
            width: parent.width
            Repeater { model: ends.all; Pick { required property var modelData; t: root.t; c: root.c; on: modelData === ends.used; text: Audio.name(modelData); note: on ? "in use" : ""; onClicked: { Audio.use(modelData); Switches.say(ends.what + ": " + text) } } }
        }
    }
    Rule { t: root.t; c: root.c; text: "Output"; more: Audio.speakers.length }
    Ends { all: Audio.speakers; used: Audio.speaker; what: "sound" }
    Rule { t: root.t; c: root.c; text: "Microphone"; more: Audio.microphones.length }
    Ends { all: Audio.microphones; used: Audio.microphone; what: "microphone" }
}
