import QtQuick
import qs.services

// How much power the processor may take.
Field {
    id: root
    required property var t
    height: rows.height + 8
    Column {
        id: rows
        width: parent.width
        Repeater {
            model: Switches.profiles
            Pick { required property var modelData; t: root.t; c: root.c; on: modelData.name === Switches.profile; text: modelData.name; note: modelData.text; onClicked: Switches.setProfile(modelData.name) }
        }
    }
}
