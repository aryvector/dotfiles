import QtQuick
import Quickshell
import qs.services

// Where the sound goes, where it comes from, and how loud each program is.
Column {
    id: root
    required property var t
    required property var c
    Head { t: root.t; c: root.c; text: "output"; note: Audio.speakers.length }
    Repeater {
        model: Audio.speakers
        Entry { required property var modelData; t: root.t; c: root.c; on: modelData === Audio.speaker; text: Audio.name(modelData); note: on ? "in use" : ""; onClicked: { Audio.use(modelData); Switches.say("sound: " + text) } }
    }
    Head { t: root.t; c: root.c; text: "microphone"; note: Audio.microphones.length }
    Repeater {
        model: Audio.microphones
        Entry { required property var modelData; t: root.t; c: root.c; on: modelData === Audio.microphone; text: Audio.name(modelData); note: on ? "in use" : ""; onClicked: { Audio.use(modelData); Switches.say("microphone: " + text) } }
    }
    Head { t: root.t; c: root.c; text: "programs"; note: Audio.programs.length ? "" : "none plays" }
    // Three high whatever plays: nothing may move under the pointer.
    ListView {
        width: parent.width; height: 114
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel { values: Audio.programs }
        delegate: Mixer {
            tone: root.t.dark.blue
            required property var modelData
            width: ListView.view.width
            t: root.t; c: root.c
            node: modelData
            label: Notifs.clean(modelData.properties["application.name"] || Audio.name(modelData), 30).toLowerCase()
        }
    }
}
