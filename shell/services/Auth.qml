pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Polkit

// Answers when a program asks for the password through polkit.
Singleton {
    id: root
    readonly property var flow: agent.item?.flow ?? null
    readonly property bool registered: agent.item?.isRegistered ?? false

    Loader {
        id: agent
        sourceComponent: PolkitAgent {}
    }
    // The agent from before may still be on its way out.
    Timer {
        property int tries: 5
        interval: 3000
        repeat: true
        running: !root.registered && tries > 0
        onTriggered: { tries--; agent.active = false; agent.active = true }
    }
}
