import QtQuick
import qs.services

// Snow on an upper edge, while the weather says snow.
BorderImage {
    readonly property int code: Weather.now?.current?.weather_code ?? 0
    visible: code >= 71 && code <= 77 || code === 85 || code === 86
    source: visible ? Qt.resolvedUrl("art/night/snow.png") : ""
    height: 24
    y: -12
    border { left: 40; right: 40 }
    horizontalTileMode: BorderImage.Repeat
    smooth: false
}
