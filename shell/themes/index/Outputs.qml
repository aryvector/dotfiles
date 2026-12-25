import QtQuick
import qs.services

// Where the sound goes and where it comes from.
Column {
    id: root
    required property var s
    spacing: 8
    Section { width: parent.width; height: 46; s: root.s; title: "output"; count: Audio.speakers.length }
    Repeater {
        model: Audio.speakers
        Pick { required property var modelData; s: root.s; on: modelData === Audio.speaker; text: Audio.name(modelData); note: on ? "in use" : ""; onClicked: { Audio.use(modelData); Switches.say("sound: " + text) } }
    }
    Section { width: parent.width; height: 46; s: root.s; title: "microphone"; count: Audio.microphones.length }
    Repeater {
        model: Audio.microphones
        Pick { required property var modelData; s: root.s; on: modelData === Audio.microphone; text: Audio.name(modelData); note: on ? "in use" : ""; onClicked: { Audio.use(modelData); Switches.say("microphone: " + text) } }
    }
}
