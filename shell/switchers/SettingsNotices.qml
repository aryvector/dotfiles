import QtQuick
import qs.services

// The rows of "notifications and sounds" in the settings.
QtObject {
    readonly property var rows: [
        { id: "quiet", name: "do not disturb", note: "only urgent ones come up, the others wait in the list", kind: "switch", on: Notifs.quiet, set: () => Notifs.toggleQuiet() },
        { id: "sounds", name: "sounds", note: "short and quiet: a notification, the end of a timer, the volume", kind: "switch", on: Sounds.on, set: () => Sounds.set(!Sounds.on) }
    ]
}
