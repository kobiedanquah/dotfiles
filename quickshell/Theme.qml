pragma Singleton

import QtQuick

QtObject {
    // TokyoNight Storm palette (aligned with Ghostty & Helix storm_mod)
    readonly property color bg: "#24283b"
    readonly property color bgDark: "#1f2335"
    readonly property color bgBar: Qt.rgba(31 / 255, 35 / 255, 53 / 255, 0.96)
    readonly property color bgSurface: "#292e42"
    readonly property color bgSelected: "#343a55"
    readonly property color bgFocus: "#2e3c64"
    readonly property color border: "#3b4261"

    readonly property color fg: "#c0caf5"
    readonly property color fgMuted: "#a9b1d6"
    readonly property color fgDim: "#565f89"

    readonly property color blue: "#7aa2f7"
    readonly property color cyan: "#7dcfff"
    readonly property color magenta: "#bb9af7"
    readonly property color green: "#9ece6a"
    readonly property color yellow: "#e0af68"
    readonly property color orange: "#ff9e64"
    readonly property color red: "#f7768e"

    // Typography
    readonly property string fontFamily: "Google Sans"
    readonly property string monoFont: "Cascadia Mono"
    readonly property int fontSize: 13
    readonly property int fontSizeSmall: 12

    // Layout (aligned with Niri's 8px gaps and corner radius)
    readonly property int barHeight: 34
    readonly property int barMargin: 8
    readonly property int radius: 8
    readonly property int pillRadius: 6
    readonly property int paddingH: 10
}
