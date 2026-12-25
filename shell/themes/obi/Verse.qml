import QtQuick

// A line of a song. Japanese has no italic, and Gelasio has no Japanese.
Serif {
    readonly property bool japanese: /[\u3040-\u30ff\u3400-\u9fff]/.test(text)
    font { family: japanese ? "Noto Serif CJK JP" : t.fonts.display; italic: !japanese }
}
