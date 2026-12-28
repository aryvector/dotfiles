import QtQuick
import qs.core

// The picture that hangs. A look has its own one (inari.jpg, inari-light.jpg); a picture of the owner stays as it is.
Image {
    required property var t
    readonly property var about: t.hung[Look.light ? "light" : "dark"]
    source: { const hung = Look.picture(t.id); return t.pictures[decodeURIComponent(hung).split("/").pop()] || !hung ? Themes.pictures + t.id + "/" + encodeURIComponent(about.file) : hung }
    asynchronous: true
    retainWhileLoading: true
}
