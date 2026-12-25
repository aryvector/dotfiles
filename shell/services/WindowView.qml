import QtQuick
import Quickshell.Wayland

// The picture of a window. Bitwarden is never captured. Nor is a window that Hyprland squeezed to nothing: that would take
// the shell down.
// Hyprland 0.57 drops a picture that is asked for just after the window has closed, says nothing, and ends the connection of
// the shell when it lets go of it ("invalid object"). So never `live`: at 144 pictures a second that was one close in 30.
// And nothing new is asked for while windows are closing (Windows.calm): the next one may be about to go too.
ScreencopyView {
    id: view
    required property var w
    property bool capture: true
    property int every: 0          // ms from one picture to the next, 0 for a still
    readonly property bool real: { const [width = 99, height = 99] = w?.lastIpcObject.size ?? []; return width > 8 && height > 8 }
    readonly property var source: capture && real && Windows.closing !== w?.address && Apps.of(w).emblem !== "bitwarden" ? w?.wayland ?? null : null
    readonly property bool calm: Windows.calm
    // Set by hand and not by a binding: what we have stays on the screen while there is no calm.
    function ask() { if (captureSource !== source) captureSource = calm ? source : null }
    onSourceChanged: ask()
    onCalmChanged: ask()
    Component.onCompleted: ask()
    Timer { interval: view.every; repeat: true; running: view.every > 0 && view.hasContent && !!view.source && view.calm; onTriggered: view.captureFrame() }
    // The first capture of a window that was resized since the last one fails without a signal. And a view drops its
    // source, also without a signal, when any window closes that it has ever shown. Ask again.
    Timer {
        interval: 50
        repeat: true
        running: view.calm && !!view.source && !view.hasContent
        onTriggered: { view.captureSource = null; view.captureSource = view.source }
    }
}
