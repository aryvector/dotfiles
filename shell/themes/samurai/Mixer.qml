import QtQuick
import qs.services

// Where the sound goes, where it comes from, and how loud each program is.
Column {
    id: root
    required property var s
    spacing: 10
    Repeater {
        model: Audio.speakers
        Pick { required property var modelData; width: root.width; s: root.s; on: modelData === Audio.speaker; sign: on && Audio.muted ? "mute" : "vol"; text: Audio.name(modelData); note: !on ? "speakers" : Audio.muted ? "in use, muted" : "in use"; count: on ? Audio.volume : ""; onClicked: Audio.use(modelData) }
    }
    Head { visible: Audio.microphones.length > 0; width: parent.width; s: root.s; text: "microphone" }
    Repeater {
        model: Audio.microphones
        Pick { required property var modelData; width: root.width; s: root.s; on: modelData === Audio.microphone; sign: "mic"; text: Audio.name(modelData); note: on ? Audio.deaf ? "in use, muted" : "in use" : ""; onClicked: Audio.use(modelData) }
    }
    Programs { width: parent.width; s: root.s; lines: Math.min(3, Audio.programs.length) }
    Mono { s: root.s; color: root.s.muted; font.pixelSize: 15; text: "scroll on the sign in the bar: volume. a click: mute" }
}
