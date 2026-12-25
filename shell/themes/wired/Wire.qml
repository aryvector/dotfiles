import QtQuick
import qs.services
import "wire.js" as Lay

// Every workspace as a pole and every window as a node, in the order they stand on the screen.
QtObject {
    id: root
    property int at: Windows.current      // the pole that is lit, in Windows.teams
    property var lit: null                // the window that is lit
    // Poles 1 to 5 always stand, the others while they exist.
    readonly property var poles: {
        const some = Windows.teams.map((team, index) => ({ id: team.id, mark: team.mark, to: team.to, name: Windows.called(team).replace(/^\d+ ?/, "") || "workspace " + team.mark, index, here: index === at,
            nodes: Lay.order(team.windows).map(w => ({ w, name: Apps.of(w).name.toLowerCase(), lit: w === lit, floating: !!w.lastIpcObject?.floating, seen: Lay.seen(w, w.monitor) })) }));
        for (let id = 1; id <= 5; id++) if (!some.some(pole => pole.id === id)) some.push({ id, mark: String(id), to: String(id), name: Windows.names[id - 1], index: -1, here: false, nodes: [] });
        return some.sort((a, b) => (a.id < 1) - (b.id < 1) || a.id - b.id);
    }

    function enter(pole) { Windows.enter(pole) }
    function travel(w) { Windows.go(w) }
}
