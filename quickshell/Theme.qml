pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    // --- Persisted appearance state ---
    property bool matchWallpaper: true
    property string wallpaperPath: defaultWallpaperPath
    property var wallpaperList: []
    property string wallpaperSourceDir: ""
    property bool stateLoaded: false

    readonly property string homeDir: String(Quickshell.env("HOME") || "")
    readonly property string defaultWallpaperPath: homeDir + "/Pictures/wallhaven-zy5jyy_3840x2160.png"
    readonly property string stateFilePath: Quickshell.statePath("appearance.json")
    readonly property url wallpaperUrl: wallpaperPath.length > 0 ? ("file://" + encodeURI(wallpaperPath)) : ""

    // --- Color extraction helpers ---
    function clamp(val, lo, hi) {
        return Math.max(lo, Math.min(hi, val));
    }

    function linearChannel(c) {
        return c <= 0.03928 ? (c / 12.92) : Math.pow((c + 0.055) / 1.055, 2.4);
    }

    function luminance(col) {
        if (!col) return 0;
        return 0.2126 * linearChannel(col.r)
             + 0.7152 * linearChannel(col.g)
             + 0.0722 * linearChannel(col.b);
    }

    function contrastRatio(c1, c2) {
        const l1 = luminance(c1);
        const l2 = luminance(c2);
        const hi = Math.max(l1, l2);
        const lo = Math.min(l1, l2);
        return (hi + 0.05) / (lo + 0.05);
    }

    function pickReadableOnColor(bgColor) {
        const darkText = Qt.color("#141414");
        const lightText = Qt.color("#ffffff");
        return contrastRatio(bgColor, lightText) >= contrastRatio(bgColor, darkText)
            ? lightText
            : darkText;
    }

    function hueDistance(h1, h2) {
        const d = Math.abs(h1 - h2);
        return Math.min(d, 1.0 - d);
    }

    function expandPath(rawPath) {
        if (!rawPath) return "";
        const trimmed = String(rawPath).trim();
        if (trimmed.startsWith("~/")) {
            return root.homeDir + trimmed.slice(1);
        }
        if (trimmed.startsWith("file://")) {
            return decodeURI(trimmed.slice(7));
        }
        return trimmed;
    }

    // --- Derived dynamic palette from ColorQuantizer ---
    readonly property var dynamicPalette: {
        const cols = quantizer.colors;
        if (!cols || cols.length === 0) return null;

        let lumSum = 0;
        for (let i = 0; i < cols.length; i++) {
            lumSum += luminance(cols[i]);
        }
        const avgLum = lumSum / cols.length;
        const lightMode = avgLum >= 0.42;

        // Pick dominant base color for surface tinting (prefer moderate saturation)
        let baseCol = cols[0];
        let bestBaseScore = -1;
        for (let i = 0; i < cols.length; i++) {
            const c = cols[i];
            const sat = c.hslSaturation >= 0 ? c.hslSaturation : 0;
            const l = c.hslLightness >= 0 ? c.hslLightness : 0.5;
            const score = (1.0 - Math.abs(l - avgLum)) + sat * 0.4;
            if (score > bestBaseScore) {
                bestBaseScore = score;
                baseCol = c;
            }
        }
        const baseH = baseCol.hslHue >= 0 ? baseCol.hslHue : 0.6;
        const baseS = baseCol.hslSaturation >= 0 ? baseCol.hslSaturation : 0.1;

        // Pick most vibrant color as primary accent
        let primaryCol = baseCol;
        let bestAccentScore = -1;
        for (let i = 0; i < cols.length; i++) {
            const c = cols[i];
            const sat = c.hslSaturation >= 0 ? c.hslSaturation : 0;
            const l = c.hslLightness >= 0 ? c.hslLightness : 0.5;
            const midBonus = Math.max(0.05, 1.0 - Math.abs(l - 0.52) * 1.5);
            const score = sat * midBonus;
            if (score > bestAccentScore) {
                bestAccentScore = score;
                primaryCol = c;
            }
        }
        const primaryH = primaryCol.hslHue >= 0 ? primaryCol.hslHue : baseH;
        const primaryS = primaryCol.hslSaturation >= 0 ? primaryCol.hslSaturation : 0.55;

        // Pick distinct secondary accent if available, else derive analogous hue
        let secondaryCol = null;
        let bestSecScore = -1;
        for (let i = 0; i < cols.length; i++) {
            const c = cols[i];
            const h = c.hslHue >= 0 ? c.hslHue : -1;
            if (h < 0 || hueDistance(h, primaryH) < 0.09) continue;
            const sat = c.hslSaturation >= 0 ? c.hslSaturation : 0;
            const l = c.hslLightness >= 0 ? c.hslLightness : 0.5;
            const score = sat * Math.max(0.05, 1.0 - Math.abs(l - 0.52) * 1.5);
            if (score > bestSecScore) {
                bestSecScore = score;
                secondaryCol = c;
            }
        }
        const secH = (secondaryCol && secondaryCol.hslHue >= 0 && bestSecScore > 0.12)
            ? secondaryCol.hslHue
            : ((primaryH + 0.10) % 1.0);
        const secS = (secondaryCol && secondaryCol.hslSaturation >= 0 && bestSecScore > 0.12)
            ? secondaryCol.hslSaturation
            : primaryS;
        const tertH = (primaryH + 0.22) % 1.0;

        if (lightMode) {
            const accent = Qt.hsla(primaryH, clamp(primaryS, 0.45, 0.85), 0.40, 1.0);
            const accent2 = Qt.hsla(secH, clamp(secS, 0.42, 0.80), 0.38, 1.0);
            const accent3 = Qt.hsla(tertH, clamp(primaryS * 0.85, 0.40, 0.78), 0.42, 1.0);
            return {
                isLight: true,
                bg: Qt.hsla(baseH, clamp(baseS * 0.26, 0.04, 0.22), 0.92, 1.0),
                bgDark: Qt.hsla(baseH, clamp(baseS * 0.24, 0.04, 0.20), 0.96, 1.0),
                bgBar: Qt.hsla(baseH, clamp(baseS * 0.24, 0.04, 0.20), 0.94, 0.93),
                bgSurface: Qt.hsla(baseH, clamp(baseS * 0.24, 0.04, 0.22), 0.87, 1.0),
                bgSelected: Qt.hsla(baseH, clamp(baseS * 0.28, 0.06, 0.25), 0.80, 1.0),
                bgFocus: Qt.hsla(primaryH, clamp(primaryS * 0.40, 0.14, 0.38), 0.83, 1.0),
                border: Qt.hsla(baseH, clamp(baseS * 0.22, 0.06, 0.22), 0.73, 1.0),
                fg: Qt.hsla(baseH, 0.16, 0.13, 1.0),
                fgMuted: Qt.hsla(baseH, 0.12, 0.34, 1.0),
                fgDim: Qt.hsla(baseH, 0.10, 0.50, 1.0),
                blue: accent,
                cyan: accent2,
                magenta: accent3,
                onAccent: pickReadableOnColor(accent),
                green: Qt.color("#1f8a4c"),
                yellow: Qt.color("#9c6d00"),
                orange: Qt.color("#c45100"),
                red: Qt.color("#c01c28")
            };
        } else {
            const accent = Qt.hsla(primaryH, clamp(primaryS, 0.45, 0.85), 0.68, 1.0);
            const accent2 = Qt.hsla(secH, clamp(secS, 0.42, 0.82), 0.70, 1.0);
            const accent3 = Qt.hsla(tertH, clamp(primaryS * 0.85, 0.42, 0.80), 0.72, 1.0);
            return {
                isLight: false,
                bg: Qt.hsla(baseH, clamp(baseS * 0.30, 0.06, 0.28), 0.13, 1.0),
                bgDark: Qt.hsla(baseH, clamp(baseS * 0.32, 0.06, 0.30), 0.10, 1.0),
                bgBar: Qt.hsla(baseH, clamp(baseS * 0.32, 0.06, 0.30), 0.11, 0.94),
                bgSurface: Qt.hsla(baseH, clamp(baseS * 0.28, 0.06, 0.26), 0.18, 1.0),
                bgSelected: Qt.hsla(baseH, clamp(baseS * 0.28, 0.08, 0.28), 0.25, 1.0),
                bgFocus: Qt.hsla(primaryH, clamp(primaryS * 0.45, 0.18, 0.44), 0.24, 1.0),
                border: Qt.hsla(baseH, clamp(baseS * 0.24, 0.08, 0.24), 0.30, 1.0),
                fg: Qt.hsla(baseH, 0.12, 0.93, 1.0),
                fgMuted: Qt.hsla(baseH, 0.10, 0.74, 1.0),
                fgDim: Qt.hsla(baseH, 0.08, 0.52, 1.0),
                blue: accent,
                cyan: accent2,
                magenta: accent3,
                onAccent: pickReadableOnColor(accent),
                green: Qt.color("#57e389"),
                yellow: Qt.color("#f8e45c"),
                orange: Qt.color("#ffa348"),
                red: Qt.color("#f66151")
            };
        }
    }

    readonly property bool usingDynamic: matchWallpaper && dynamicPalette !== null
    readonly property bool isLight: usingDynamic ? dynamicPalette.isLight : false
    readonly property string themeLabel: !matchWallpaper
        ? "Adwaita Dark"
        : (usingDynamic ? (isLight ? "Wallpaper · Light" : "Wallpaper · Dark") : "Wallpaper · Loading")

    // --- Active palette (Adaptive Wallpaper when ON, Adwaita Dark when OFF) ---
    readonly property color bg: usingDynamic ? dynamicPalette.bg : "#242424"
    readonly property color bgDark: usingDynamic ? dynamicPalette.bgDark : "#1e1e1e"
    readonly property color bgBar: usingDynamic ? dynamicPalette.bgBar : Qt.rgba(36 / 255, 36 / 255, 36 / 255, 0.95)
    readonly property color bgSurface: usingDynamic ? dynamicPalette.bgSurface : "#303030"
    readonly property color bgSelected: usingDynamic ? dynamicPalette.bgSelected : "#3d3d3d"
    readonly property color bgFocus: usingDynamic ? dynamicPalette.bgFocus : "#1e324a"
    readonly property color border: usingDynamic ? dynamicPalette.border : "#454545"

    readonly property color fg: usingDynamic ? dynamicPalette.fg : "#ffffff"
    readonly property color fgMuted: usingDynamic ? dynamicPalette.fgMuted : "#c0bfbc"
    readonly property color fgDim: usingDynamic ? dynamicPalette.fgDim : "#9a9996"

    readonly property color blue: usingDynamic ? dynamicPalette.blue : "#3584e4"
    readonly property color cyan: usingDynamic ? dynamicPalette.cyan : "#62a0ea"
    readonly property color magenta: usingDynamic ? dynamicPalette.magenta : "#c061cb"
    readonly property color onAccent: usingDynamic ? dynamicPalette.onAccent : "#ffffff"

    readonly property color green: usingDynamic ? dynamicPalette.green : "#33d17a"
    readonly property color yellow: usingDynamic ? dynamicPalette.yellow : "#f6d32d"
    readonly property color orange: usingDynamic ? dynamicPalette.orange : "#ff7800"
    readonly property color red: usingDynamic ? dynamicPalette.red : "#ed333b"

    readonly property var paletteSwatches: [bg, bgSurface, blue, cyan, magenta]

    // --- System font & scaling (synced live with org.gnome.desktop.interface) ---
    FontMetrics {
        id: defaultFontMetrics
    }

    property string systemFontFamily: defaultFontMetrics.font.family || "Adwaita Sans"
    property real systemFontPointSize: defaultFontMetrics.font.pointSize > 0 ? defaultFontMetrics.font.pointSize : 11.0
    property string systemMonoFamily: "Adwaita Mono"
    property real textScalingFactor: 1.0

    function parsePangoFont(raw) {
        if (!raw) return null;
        const cleaned = String(raw).trim().replace(/^['"]|['"]$/g, "").trim();
        if (cleaned.length === 0) return null;
        const match = cleaned.match(/^(.*?)\s+(\d+(?:\.\d+)?)$/);
        if (!match) return { family: cleaned, size: -1 };
        let family = match[1].trim();
        const size = parseFloat(match[2]);
        // Strip optional trailing Pango style words
        family = family.replace(/\s+(Thin|UltraLight|ExtraLight|Light|SemiLight|Book|Regular|Medium|SemiBold|DemiBold|Bold|ExtraBold|UltraBold|Heavy|Black|Italic|Oblique|Condensed|Expanded)+$/i, "").trim();
        return { family: family, size: isNaN(size) ? -1 : size };
    }

    function handleSystemFontLine(line) {
        if (!line) return;
        const idx = line.indexOf(":");
        if (idx < 0) return;
        const key = line.slice(0, idx).trim();
        const val = line.slice(idx + 1).trim();
        if (key === "font-name") {
            const parsed = parsePangoFont(val);
            if (parsed) {
                if (parsed.family.length > 0) root.systemFontFamily = parsed.family;
                if (parsed.size > 0) root.systemFontPointSize = parsed.size;
            }
        } else if (key === "monospace-font-name") {
            const parsed = parsePangoFont(val);
            if (parsed && parsed.family.length > 0) {
                root.systemMonoFamily = parsed.family;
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

    // --- Typography (in points, respecting system font + text-scaling-factor + monitor scale) ---
    readonly property string fontFamily: systemFontFamily
    readonly property string monoFont: systemMonoFamily
    readonly property real fontSize: Math.max(7.0, systemFontPointSize * textScalingFactor)
    readonly property real fontSizeSmall: Math.max(6.5, fontSize * 0.92)
    readonly property real fontSizeCaption: Math.max(6.0, fontSize * 0.84)
    readonly property real fontSizeLarge: fontSize * 1.35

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

    // --- Actions ---
    function setMatchWallpaper(enabled) {
        if (root.matchWallpaper === !!enabled) return;
        root.matchWallpaper = !!enabled;
        saveState();
    }

    function toggleMatchWallpaper() {
        setMatchWallpaper(!root.matchWallpaper);
    }

    function setWallpaper(path) {
        const expanded = expandPath(path);
        if (!expanded || expanded === root.wallpaperPath) return;
        root.wallpaperPath = expanded;
        if (root.wallpaperList.indexOf(expanded) === -1) {
            root.wallpaperList = [expanded].concat(root.wallpaperList);
        }
        saveState();
    }

    function nextWallpaper() {
        if (root.wallpaperList.length === 0) return;
        const idx = root.wallpaperList.indexOf(root.wallpaperPath);
        const nextIdx = (idx + 1) % root.wallpaperList.length;
        setWallpaper(root.wallpaperList[nextIdx]);
    }

    function refreshWallpapers() {
        if (wallpaperScanner.running) wallpaperScanner.running = false;
        wallpaperScanner.running = true;
    }

    function saveState() {
        if (!root.stateLoaded) return;
        const payload = JSON.stringify({
            matchWallpaper: root.matchWallpaper,
            wallpaperPath: root.wallpaperPath
        }, null, 2) + "\n";

        Quickshell.execDetached([
            "sh", "-c",
            "mkdir -p \"$(dirname \"$1\")\" && printf '%s' \"$2\" > \"$1\"",
            "_", root.stateFilePath, payload
        ]);
    }

    // --- Color extraction ---
    ColorQuantizer {
        id: quantizer
        source: root.wallpaperUrl
        depth: 3
        rescaleSize: 128
    }

    // --- State persistence loader ---
    FileView {
        id: stateFile
        path: root.stateFilePath
        preload: true
        printErrors: false

        onLoaded: {
            try {
                const parsed = JSON.parse(stateFile.text());
                if (typeof parsed.matchWallpaper === "boolean") {
                    root.matchWallpaper = parsed.matchWallpaper;
                }
                if (typeof parsed.wallpaperPath === "string" && parsed.wallpaperPath.length > 0) {
                    root.wallpaperPath = root.expandPath(parsed.wallpaperPath);
                }
            } catch (err) {
                console.warn("Appearance state parse error:", err);
            }
            root.stateLoaded = true;
        }

        onLoadFailed: {
            root.stateLoaded = true;
            root.saveState();
        }
    }

    // --- Wallpaper folder scanner (~/Pictures/Wallpapers, fallback ~/Pictures) ---
    Process {
        id: wallpaperScanner
        running: true
        command: [
            "sh", "-c",
            "wdir=\"$HOME/Pictures/Wallpapers\"; pdir=\"$HOME/Pictures\"; " +
            "scan() { find \"$1\" -maxdepth 1 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' -o -iname '*.bmp' -o -iname '*.avif' -o -iname '*.jxl' \\) 2>/dev/null | sort; }; " +
            "if [ -d \"$wdir\" ]; then out=$(scan \"$wdir\"); if [ -n \"$out\" ]; then printf 'DIR:%s\\n%s\\n' \"$wdir\" \"$out\"; exit 0; fi; fi; " +
            "if [ -d \"$pdir\" ]; then out=$(scan \"$pdir\"); printf 'DIR:%s\\n%s\\n' \"$pdir\" \"$out\"; fi"
        ]

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n").map(l => l.trim()).filter(l => l.length > 0);
                let dir = "";
                const files = [];
                for (const line of lines) {
                    if (line.startsWith("DIR:")) {
                        dir = line.slice(4);
                    } else {
                        files.push(line);
                    }
                }
                if (root.wallpaperPath.length > 0 && files.indexOf(root.wallpaperPath) === -1) {
                    files.unshift(root.wallpaperPath);
                }
                root.wallpaperSourceDir = dir;
                root.wallpaperList = files;
            }
        }
    }

    // --- Live GNOME/GTK system font & text-scaling monitor ---
    Process {
        id: systemFontMonitor
        running: true
        command: [
            "sh", "-c",
            "printf 'font-name: %s\\n' \"$(gsettings get org.gnome.desktop.interface font-name 2>/dev/null)\"; " +
            "printf 'monospace-font-name: %s\\n' \"$(gsettings get org.gnome.desktop.interface monospace-font-name 2>/dev/null)\"; " +
            "printf 'text-scaling-factor: %s\\n' \"$(gsettings get org.gnome.desktop.interface text-scaling-factor 2>/dev/null)\"; " +
            "exec gsettings monitor org.gnome.desktop.interface 2>/dev/null"
        ]

        stdout: SplitParser {
            onRead: data => root.handleSystemFontLine(data)
        }
    }

    // --- IPC controls: qs ipc call appearance <method> [args] ---
    IpcHandler {
        target: "appearance"

        function toggle(): void {
            root.toggleMatchWallpaper();
        }

        function setMatchWallpaper(enabled: bool): void {
            root.setMatchWallpaper(enabled);
        }

        function setWallpaper(path: string): void {
            root.setWallpaper(path);
        }

        function next(): void {
            root.nextWallpaper();
        }

        function refresh(): void {
            root.refreshWallpapers();
        }
    }
}
