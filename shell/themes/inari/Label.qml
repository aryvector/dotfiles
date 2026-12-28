import QtQuick

// Words that stand on the picture itself, in the colour that reads on it. Numbers and headings there are Big in c.sky.
Say {
    required property var c
    property bool hot: false          // it is due
    size: 30
    color: hot ? c.skyHot : c.sky
}
