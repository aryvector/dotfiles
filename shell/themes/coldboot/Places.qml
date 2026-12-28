import QtQuick

// The menu "Places": the folders.
Popout {
    id: root
    required property var folders
    wide: 300
    Column {
        width: parent.width
        Repeater {
            model: root.folders.list
            Pick { required property var modelData; t: root.t; c: root.c; menu: true; art: modelData[1]; text: modelData[0]; onClicked: { root.visible = false; root.folders.open(modelData[0]) } }
        }
    }
}
