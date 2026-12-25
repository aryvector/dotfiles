import QtQuick
import qs.services

// Light, widgets or motion: what is not taken from another theme, as tags in a row.
Row {
    id: root
    property int at                 // in Switch.rows
    property var times: []          // how long the change of this face takes: none, less, full
    readonly property string key: Switch.rows[at].key
    readonly property var widgets: Switch.t.widgets ?? []
    spacing: 10
    Repeater {
        model: root.key === "light" ? ["dark", "light", Sun.text] : root.key === "motion" ? root.times : root.key === "widgets" ? root.widgets : []
        Tag {
            required property string modelData
            required property int index
            text: modelData
            on: root.key === "light" ? index === Switch.light : root.key === "motion" ? Switch.motions[index] === Switch.draft.motion : !Switch.draft.hidden.includes(modelData)
            aimed: Switch.row === root.at && root.key === "widgets" && index === Switch.chip
            onClicked: {
                Switch.row = root.at;
                if (root.key === "light") Switch.setLight(index);
                else if (root.key === "motion") Switch.change({ motion: Switch.motions[index] });
                else { Switch.chip = index; Switch.toggle(modelData) }
            }
        }
    }
    Mono { visible: root.key === "widgets" && !root.widgets.length; height: 36; verticalAlignment: Text.AlignVCenter; text: "this theme has none to switch off" }
}
