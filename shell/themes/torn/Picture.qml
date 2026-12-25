import QtQuick

// The first of a few pictures that is there. Those of other people come first, see wallpapers/others/README.md. The last is the theme's own and always there.
Image {
    id: root
    property var from: []
    property int at: 0
    readonly property bool there: status === Image.Ready
    onFromChanged: at = 0
    source: from[at] ?? ""
    asynchronous: true
    onStatusChanged: if (status === Image.Error && at < from.length - 1) Qt.callLater(() => at++)
}
