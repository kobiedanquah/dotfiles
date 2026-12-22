pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property string deviceName: ""
    property int currentRaw: 0
    property int maxRaw: 0
    property bool ready: false

    readonly property bool available: deviceName.length > 0 && maxRaw > 0
    readonly property real value: available ? Math.max(0.0, Math.min(1.0, currentRaw / maxRaw)) : 0.0
    readonly property int percent: Math.round(value * 100)

    function setBrightness(ratio) {
        if (!available) return;
        const clamped = Math.max(0.01, Math.min(1.0, ratio));
        const targetRaw = Math.max(1, Math.round(clamped * maxRaw));
        if (targetRaw === currentRaw) return;
        currentRaw = targetRaw;

        // Use systemd-logind DBus SetBrightness (works without root or brightnessctl)
        Quickshell.execDetached([
            "busctl", "call",
            "org.freedesktop.login1",
            "/org/freedesktop/login1/session/auto",
            "org.freedesktop.login1.Session",
            "SetBrightness", "ssu",
            "backlight", root.deviceName, String(targetRaw)
        ]);
    }

    function setPercent(pct) {
        setBrightness(pct / 100.0);
    }

    function step(deltaRatio) {
        setBrightness(value + deltaRatio);
    }

    // Discover first backlight device in /sys/class/backlight
    Process {
        id: discoverProc
        running: true
        command: [
            "sh", "-c",
            "for d in /sys/class/backlight/*; do [ -d \"$d\" ] || continue; " +
            "printf '%s\\n%s\\n%s\\n' \"$(basename \"$d\")\" \"$(cat \"$d/brightness\")\" \"$(cat \"$d/max_brightness\")\"; exit 0; done"
        ]

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                if (lines.length >= 3) {
                    const name = lines[0].trim();
                    const cur = parseInt(lines[1].trim(), 10);
                    const max = parseInt(lines[2].trim(), 10);
                    if (name.length > 0 && !isNaN(cur) && !isNaN(max) && max > 0) {
                        root.deviceName = name;
                        root.maxRaw = max;
                        root.currentRaw = cur;
                        root.ready = true;
                    }
                }
            }
        }
    }

    // Watch sysfs brightness file for external changes
    FileView {
        id: brightnessFile
        path: root.deviceName.length > 0 ? `/sys/class/backlight/${root.deviceName}/brightness` : ""
        watchChanges: true
        preload: true
        printErrors: false

        onFileChanged: reload()
        onLoaded: {
            const parsed = parseInt(brightnessFile.text().trim(), 10);
            if (!isNaN(parsed) && root.maxRaw > 0) {
                root.currentRaw = parsed;
            }
        }
    }

    IpcHandler {
        target: "brightness"

        function up(): void {
            root.step(0.05);
        }

        function down(): void {
            root.step(-0.05);
        }

        function set(percent: int): void {
            root.setPercent(percent);
        }
    }
}
