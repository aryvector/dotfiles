import QtQuick
import Quickshell.Hyprland
import qs.services

// The picture of a window, whole and upright, as it is now.
WindowView {
    id: view
    property bool quick: false       // the one that is chosen: as smooth as a film
    capture: false
    every: quick ? 33 : 400
    // Text shrunk by more than half loses strokes otherwise.
    layer { enabled: view.hasContent; mipmap: true; smooth: true; textureSize: Qt.size(2 * width, 2 * height) }
    onSourceSizeChanged: if (sourceSize.height > 0 && Math.abs(sourceSize.width / sourceSize.height * height / width - 1) > 0.01) Hyprland.refreshToplevels()
}
