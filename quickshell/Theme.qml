pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    signal shellPopupToggle(string name)
    signal shellPopupsClose()

    function clamp(val, lo, hi) {
        return Math.max(lo, Math.min(hi, val));
    }

    // --- Ayu Mirage palette ---
    readonly property color bg: "#1f2430"
    readonly property color bgDark: "#1a1f29"
    readonly property color bgBar: Qt.rgba(31 / 255, 36 / 255, 48 / 255, 0.95)
    readonly property color bgSurface: "#272d3c"
    readonly property color bgSelected: "#323a4d"
    readonly property color bgFocus: "#2b364d"
    readonly property color border: "#384155"

    readonly property color fg: "#cccac2"
    readonly property color fgMuted: "#a2a6b2"
    readonly property color fgDim: "#707a8c"

    readonly property color blue: "#ffcc66"
    readonly property color cyan: "#73d0ff"
    readonly property color magenta: "#dfbfff"
    readonly property color onAccent: "#1a1f29"

    readonly property color green: "#87d96c"
    readonly property color yellow: "#ffd173"
    readonly property color orange: "#ffad66"
    readonly property color red: "#f28779"

    // --- System font & scaling (synced live with org.gnome.desktop.interface) ---
    FontMetrics {
        id: defaultFontMetrics
    }

    property string systemMonoFamily: "Adwaita Mono"
    property real systemMonoPointSize: defaultFontMetrics.font.pointSize > 0 ? defaultFontMetrics.font.pointSize : 11.0
    property real textScalingFactor: 1.0

    function parsePangoFont(raw) {
        if (!raw) return null;
        const cleaned = String(raw).trim().replace(/^['"]|['"]$/g, "").trim();
        if (cleaned.length === 0) return null;
        const match = cleaned.match(/^(.*?)\s+(\d+(?:\.\d+)?)$/);
        if (!match) return { family: cleaned, size: -1 };
        let family = match[1].trim();
        const size = parseFloat(match[2]);
        family = family.replace(/\s+(Thin|UltraLight|ExtraLight|Light|SemiLight|Book|Regular|Medium|SemiBold|DemiBold|Bold|ExtraBold|UltraBold|Heavy|Black|Italic|Oblique|Condensed|Expanded)+$/i, "").trim();
        return { family: family, size: isNaN(size) ? -1 : size };
    }

    function handleSystemFontLine(line) {
        if (!line) return;
        const idx = line.indexOf(":");
        if (idx < 0) return;
        const key = line.slice(0, idx).trim();
        const val = line.slice(idx + 1).trim();
        if (key === "monospace-font-name") {
            const parsed = parsePangoFont(val);
            if (parsed) {
                if (parsed.family.length > 0) root.systemMonoFamily = parsed.family;
                if (parsed.size > 0) root.systemMonoPointSize = parsed.size;
            }
        } else if (key === "text-scaling-factor") {
            const factor = parseFloat(val);
            if (!isNaN(factor) && factor >= 0.5 && factor <= 3.0) {
                root.textScalingFactor = factor;
            }
        }
    }

    FontMetrics {
        id: uiFontMetrics
        font.family: root.fontFamily
        font.pointSize: root.fontSize
    }

    // --- Typography (monospace only, synced with system monospace-font-name + text-scaling-factor) ---
    readonly property string fontFamily: systemMonoFamily
    readonly property string monoFont: systemMonoFamily
    readonly property real fontSize: Math.max(7.0, systemMonoPointSize * textScalingFactor)
    readonly property real fontSizeSmall: Math.max(6.5, fontSize * 0.92)
    readonly property real fontSizeCaption: Math.max(6.0, fontSize * 0.84)
    readonly property real fontSizeLarge: fontSize * 1.35
    readonly property real iconPointSize: fontSize * 1.15

    // --- Layout (proportionally scaled to system font metrics; Niri gaps/radius stay 8 logical px) ---
    readonly property real uiScale: clamp(fontSize / 10.0, 0.75, 2.2)
    readonly property int lineHeight: Math.max(14, Math.ceil(uiFontMetrics.height))
    readonly property int pillHeight: lineHeight + Math.round(7 * uiScale)
    readonly property int barHeight: pillHeight + Math.round(10 * uiScale)
    readonly property int barMargin: 8
    readonly property int radius: 8
    readonly property int pillRadius: 6
    readonly property int paddingH: Math.round(9 * uiScale)
    readonly property int pillPaddingH: Math.round(12 * uiScale)
    readonly property int iconSize: Math.round(15 * uiScale)
    readonly property int popupWidthCompact: Math.round(256 * uiScale)
    readonly property int popupWidth: Math.round(316 * uiScale)
    readonly property int popupWidthWide: Math.round(340 * uiScale)

    // --- Live GNOME/GTK system font & text-scaling monitor ---
    Process {
        id: systemFontMonitor
        running: true
        command: [
            "sh", "-c",
            "printf 'monospace-font-name: %s\\n' \"$(gsettings get org.gnome.desktop.interface monospace-font-name 2>/dev/null)\"; " +
            "printf 'text-scaling-factor: %s\\n' \"$(gsettings get org.gnome.desktop.interface text-scaling-factor 2>/dev/null)\"; " +
            "exec gsettings monitor org.gnome.desktop.interface 2>/dev/null"
        ]

        stdout: SplitParser {
            onRead: data => root.handleSystemFontLine(data)
        }
    }

    // --- Shell IPC controls: qs ipc call shell <method> [args] ---
    IpcHandler {
        target: "shell"

        function togglePopup(name: string): void {
            root.shellPopupToggle(name);
        }

        function closePopups(): void {
            root.shellPopupsClose();
        }

        function toggleDnd(): void {
            Notifications.dnd = !Notifications.dnd;
        }

        function clearNotifications(): void {
            Notifications.clearAll();
        }
    }
}
