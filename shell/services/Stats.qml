pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Load and heat of the processor and the graphics card, and the memory. NaN where the machine has no such sensor.
Singleton {
    id: root
    property real cpu: NaN          // percent
    property real cpuHeat: NaN      // degrees Celsius
    property real gpu: NaN
    property real gpuHeat: NaN
    property real memory: 0         // gigabytes in use
    property real memoryAll: 0
    property real disk: 0           // gigabytes in use on /, and all of it
    property real diskAll: 0
    property var disks: []          // every disk there is: [{ name, path, used, all }], the one of the system first
    // The last two minutes, oldest first, in percent.
    property var past: ({ cpu: Array(60).fill(0), gpu: Array(60).fill(0), memory: Array(60).fill(0) })
    property var last: [0, 0]       // processor time so far: all, idle

    function value(file) {
        if (!file.path) return NaN;
        file.reload();
        return parseInt(file.text());
    }
    property real at: 0             // when the last ones were read: more than one part of a theme asks
    function read() {
        if (Date.now() - at < 1500) return;
        at = Date.now();
        stat.reload();
        const times = stat.text().split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number);
        const now = [times.reduce((a, b) => a + b, 0), times[3] + times[4]];
        if (last[0] && now[0] > last[0]) cpu = 100 * (1 - (now[1] - last[1]) / (now[0] - last[0]));
        last = now;
        mem.reload();
        const size = name => Number(new RegExp(name + ":\\s+(\\d+)").exec(mem.text())?.[1] ?? 0) * 1024 / 1e9;
        memoryAll = size("MemTotal");
        memory = memoryAll - size("MemAvailable");
        cpuHeat = value(cpuTemp) / 1000;
        gpu = value(gpuBusy);
        gpuHeat = value(gpuTemp) / 1000;
        const on = (name, value) => [...past[name].slice(1), value || 0];
        past = { cpu: on("cpu", cpu), gpu: on("gpu", gpu), memory: on("memory", 100 * memory / memoryAll) };
    }

    FileView { id: stat; path: "/proc/stat"; blockAllReads: true }
    FileView { id: mem; path: "/proc/meminfo"; blockAllReads: true }
    FileView { id: cpuTemp; blockAllReads: true }
    FileView { id: gpuBusy; blockAllReads: true }
    FileView { id: gpuTemp; blockAllReads: true }

    // The numbers of the sensors change from one start of the machine to the next. The card is the one with the most memory.
    Process {
        running: true
        command: ["sh", "-c", `
            grep -lxE 'k10temp|zenpower|coretemp' /sys/class/hwmon/*/name | head -1 | sed 's/name$/temp1_input/'
            card=$(grep -H . /sys/class/drm/card*/device/mem_info_vram_total | sort -t: -k2 -n | tail -1 | sed 's/mem_info_vram_total.*//')
            [ -z "$card" ] || ls "$card"gpu_busy_percent "$card"hwmon/hwmon*/temp1_input`]
        stdout: StdioCollector {
            onStreamFinished: {
                const paths = text.split("\n");
                cpuTemp.path = paths.find(p => p.startsWith("/sys/class/hwmon/")) ?? "";
                gpuBusy.path = paths.find(p => p.endsWith("busy_percent")) ?? "";
                gpuTemp.path = paths.find(p => p.startsWith("/sys/class/drm/") && p.endsWith("_input")) ?? "";
                root.at = 0;
                root.read();
            }
        }
    }
    Process {
        running: Busy.looking || Windows.bare.length > 0
        command: ["df", "-B1", "--output=used,size", "/"]
        stdout: StdioCollector {
            onStreamFinished: {
                const line = text.split("\n")[1];    // none when nobody looks any more and df was stopped
                if (line) [root.disk, root.diskAll] = line.trim().split(/\s+/).map(n => n / 1e9);
            }
        }
    }
    // One line for each device: btrfs shows the same one at many places, the shortest is where it hangs.
    Process {
        running: Busy.sheet === "dashboard"
        command: ["df", "-lB1", "--output=source,fstype,used,size,target"]
        stdout: StdioCollector {
            onStreamFinished: {
                const all = {};
                for (const line of text.split("\n").slice(1)) {
                    const [, source, type, used, size, path] = /^(\S+)\s+(\S+)\s+(\d+)\s+(\d+)\s+(.+)$/.exec(line) ?? [];
                    if (!source?.startsWith("/dev/") || /^\/(boot|efi)\b/.test(path) || size < 4e9 || /^(squashfs|iso9660)$/.test(type)) continue;
                    if (!all[source] || path.length < all[source].path.length) all[source] = { name: path === "/" ? "system" : Notifs.clean(path.split("/").pop(), 20), path, used: used / 1e9, all: size / 1e9 };
                }
                if (Object.keys(all).length) root.disks = Object.values(all).sort((a, b) => (b.path === "/") - (a.path === "/") || a.path.localeCompare(b.path)).slice(0, 4);
            }
        }
    }
    Timer {
        interval: 2000
        repeat: true
        triggeredOnStart: true
        running: Windows.bare.length > 0 || Busy.looking
        onTriggered: root.read()
    }
}
