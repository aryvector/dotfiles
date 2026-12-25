import QtQuick
import qs.services

// Where the sound goes and where it comes from.
Column {
    id: root
    required property var t
    required property var c
    spacing: 8
    Head { t: root.t; c: root.c; text: "output"; more: Audio.speakers.length }
    Repeater {
        model: Audio.speakers
        Pick { required property var modelData; t: root.t; c: root.c; on: modelData === Audio.speaker; text: Audio.name(modelData); note: on ? "in use" : ""; onClicked: { Audio.use(modelData); Switches.say("sound: " + text) } }
    }
    Head { t: root.t; c: root.c; text: "microphone"; more: Audio.microphones.length }
    Repeater {
        model: Audio.microphones
        Pick { required property var modelData; t: root.t; c: root.c; on: modelData === Audio.microphone; text: Audio.name(modelData); note: on ? "in use" : ""; onClicked: { Audio.use(modelData); Switches.say("microphone: " + text) } }
    }
}
