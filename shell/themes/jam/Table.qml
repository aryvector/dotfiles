import QtQuick

// The table once more, nearer: for the launcher, the window switcher and the lock screen. `k` is the size of a place on the picture
// (2560 wide), `at` the point of it that lies in the upper left corner. Another picture fills the room as it is.
Item {
    id: root
    required property var t
    required property bool light
    required property string picture
    property bool needed: true          // while its window is not open it loads nothing
    property real k: Math.max(width / 2560, height / 1707)
    property point at: Qt.point((2560 - width / k) / 2, 0)
    readonly property bool hers: picture.endsWith("/table.jpg")
    readonly property bool lost: !picture || theirs.status === Image.Error
    readonly property bool ready: theirs.status === Image.Ready || mine.status === Image.Ready
    clip: true
    Rectangle { anchors.fill: parent; color: root.light ? "#e09661" : "#4a2113" }
    Image {
        id: theirs
        x: root.hers ? -root.at.x * root.k : 0; y: root.hers ? -root.at.y * root.k : 0
        width: root.hers ? 2560 * root.k : root.width; height: root.hers ? 1707 * root.k : root.height
        source: !root.needed ? "" : root.hers && !root.light ? root.picture.replace(/(night\/)?table\.jpg$/, "night/table.jpg") : root.picture
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    Image {
        id: mine
        x: -root.at.x * root.k; y: -root.at.y * root.k
        width: 2560 * root.k; height: 1707 * root.k
        source: root.needed && root.lost ? root.t.dir + "art/table-" + (root.light ? "day" : "night") + ".jpg" : ""
        asynchronous: true
    }
}
