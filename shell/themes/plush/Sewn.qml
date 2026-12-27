import QtQuick

// A picture of art/, made by draw.mjs: one for the day and one for the night, never loaded larger than it is shown.
Image {
    required property var t
    property bool light: true
    property string name
    source: name ? t.dir + "art/" + name + (light ? ".png" : "-night.png") : ""
    mipmap: true
    smooth: true
}
