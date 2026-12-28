pragma Singleton
import QtQuick
import Quickshell

// The places above tiled windows that take the mouse, see Reach.qml.
Singleton {
    id: root
    property var items: []        // each Reach there is
    property var places: ({})     // the name of a screen: where they lie on it, see ReachWindow.qml
    function add(item) { items = [...items, item] }
    function drop(item) { items = items.filter(i => i !== item) }
    function hold(name, place) { const all = Object.assign({}, places); if (place) all[name] = place; else delete all[name]; places = all; }
}
