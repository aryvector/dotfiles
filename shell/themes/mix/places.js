.pragma library

// Where things stand in the bar, for the bar and for the paper plates that slip into it (Strip.qml). In units.
const MOST = 14, AWAY = 5;                                            // so many windows are drawn, and of other workspaces on an empty one
function reel(others) { return 760 + 46 * others }                    // the first window; others: workspaces that are not 1 to 9
function middle(others, windows) { return reel(others) + 42 * Math.min(MOST, windows) + (windows ? 14 : 0) }
const meters = { end: 566 };                                          // from the right edge of the screen; Bar.qml writes it down
