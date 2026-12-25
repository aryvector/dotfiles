pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Mullvad. Without it `state` stays empty.
Singleton {
    id: root
    property string state: ""      // connected, connecting, disconnecting, disconnected, error
    property string place: ""      // "se-got", from the name of the relay

    // Only services/Switches.qml calls this, after the second yes: it shows the real address.
    function disconnect() { Quickshell.execDetached(["mullvad", "disconnect"]) }
    function connect() { Quickshell.execDetached(["mullvad", "connect"]) }

    Process {
        id: listen
        running: true
        // setpriv: the listener goes when the shell crashes.
        command: ["setpriv", "--pdeathsig", "TERM", "mullvad", "status", "-j", "listen"]
        stdout: SplitParser {
            onRead: line => {
                try {
                    const s = JSON.parse(line);
                    root.state = s.state ?? "";
                    root.place = (s.details?.location?.hostname ?? "").split("-").slice(0, 2).join("-");
                } catch (e) {}   // a line of plain text
            }
        }
        onExited: code => { root.state = ""; if (code !== 127) again.start() }
    }
    Timer { id: again; interval: 10000; onTriggered: listen.running = true }
}
