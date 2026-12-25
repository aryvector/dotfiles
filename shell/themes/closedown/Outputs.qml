import QtQuick
import qs.services

// Where the sound goes and where it comes from.
Column {
    id: root
    required property var t
    spacing: 8
    Heading { t: root.t; text: "output"; note: Audio.speakers.length }
    Repeater {
        model: Audio.speakers
        Pick { required property var modelData; t: root.t; on: modelData === Audio.speaker; text: Audio.name(modelData); note: on ? "in use" : ""; onClicked: { Audio.use(modelData); Switches.say("sound: " + text) } }
    }
    Heading { t: root.t; text: "microphone"; note: Audio.microphones.length }
    Repeater {
        model: Audio.microphones
        Pick { required property var modelData; t: root.t; on: modelData === Audio.microphone; text: Audio.name(modelData); note: on ? "in use" : ""; onClicked: { Audio.use(modelData); Switches.say("microphone: " + text) } }
    }
}
