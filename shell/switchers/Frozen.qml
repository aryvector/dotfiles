import QtQuick
import Quickshell.Wayland
import qs.services

// A picture of the screen as it is at this moment, windows included. Until it is there nothing is drawn.
ScreencopyView {
    id: root
    signal taken                  // and on the screen
    property bool done: false
    function finish() { if (!done) { done = true; taken() } }
    live: false
    Component.onCompleted: Busy.ownShare()
    Connections {
        target: root.Window.window
        enabled: root.hasContent && !root.done
        function onFrameSwapped() { root.finish() }
    }
    // The change goes on without a picture.
    Timer { interval: 500; running: !root.done; onTriggered: root.finish() }
}
