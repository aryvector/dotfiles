import QtQuick

// Titles and numbers: Londrina, like the clock on the wall. What Londrina does not have, Japanese and signs, stays in Dela Gothic, and
// so does the running head (`head`). Both lines are trimmed to 1 em with the letters standing on the same height. Yusei Magic has the
// same line as Dela Gothic: small words on buttons are `head` with that family, Londrina is too tight for them.
Text {
    required property var s
    property bool head: false
    readonly property bool other: head || /[^\u0000-\u024f–—‘’“”…]/.test(text)
    color: s.fg
    textFormat: Text.PlainText
    font { family: other ? s.display : s.digits; pixelSize: 26 }
    topPadding: (other ? -0.224 : -0.009) * font.pixelSize
    bottomPadding: (other ? -0.224 : -0.174) * font.pixelSize
}
