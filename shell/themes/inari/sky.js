.pragma library
// The sign of the weather, from its code (WMO).
function sign(code) { return code === undefined ? "cloud" : code < 2 ? "sun" : code < 4 ? "cloud" : code < 50 ? "fog" : code >= 95 ? "storm" : code >= 71 && code < 78 || code === 85 || code === 86 ? "snow" : "rain" }
