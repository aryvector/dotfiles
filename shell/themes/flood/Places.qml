import QtQuick

// The folders of the owner.
Popout {
    id: root
    Folders { id: folders }
    wide: 320
    Column {
        width: parent.width
        Repeater {
            model: folders.list
            Pick { required property var modelData; t: root.t; c: root.c; menu: true; sign: modelData[1]; text: modelData[0]; onClicked: { root.visible = false; folders.open(modelData[0]) } }
        }
    }
}
