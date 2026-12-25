import QtQuick
import qs.services

// How much power the processor may take.
Column {
    id: root
    required property var t
    required property var c
    spacing: 8
    Repeater {
        model: Switches.profiles
        Pick {
            required property var modelData
            t: root.t; c: root.c
            on: modelData.name === Switches.profile
            text: modelData.name
            note: modelData.text
            onClicked: Switches.setProfile(modelData.name)
        }
    }
}
