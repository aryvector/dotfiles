.pragma library

// How wide each of the things in a Row may get so that together they fit in `room`: what is short keeps its width, only the
// long ones give way. Each says how wide it would like to be, with `wish` or with its implicitWidth.
//   Row { id: buttons; readonly property real most: Share.most(buttons, 400); Repeater { ...; Key { width: Math.min(implicitWidth, buttons.most) } } }
function most(row, room) {
    const wishes = [];
    for (let i = 0; i < row.children.length; i++) { const one = row.children[i], wish = one.visible ? one.wish ?? one.implicitWidth : 0; if (wish > 0) wishes.push(wish) }
    wishes.sort((a, b) => a - b);
    let left = room - row.spacing * (wishes.length - 1), more = wishes.length;
    for (const wish of wishes) {
        if (wish * more > left) return Math.max(0, Math.floor(left / more));
        left -= wish;
        more--;
    }
    return 100000;
}
