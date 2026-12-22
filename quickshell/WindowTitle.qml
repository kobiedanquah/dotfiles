import Quickshell
import QtQuick

Item {
    id: root

    required property string screenName
    readonly property var activeWindow: Niri.activeWindowForOutput(screenName)
    readonly property bool outputFocused: Niri.isOutputFocused(screenName)

    function resolveAppName(appId) {
        if (!appId) return "";
        const entry = DesktopEntries.heuristicLookup(appId);
        if (entry && entry.name && entry.name.length > 0) {
            return entry.name;
        }
        const parts = appId.split(".");
        const name = parts[parts.length - 1];
        return name.charAt(0).toUpperCase() + name.slice(1);
    }

    readonly property string appName: (!Niri.overviewOpen && activeWindow && activeWindow.app_id)
        ? resolveAppName(activeWindow.app_id)
        : ""
    readonly property bool hasContent: appName.length > 0

    implicitWidth: hasContent ? (appLabel.implicitWidth + Theme.pillPaddingH) : 0
    implicitHeight: pill.implicitHeight
    clip: true

    Rectangle {
        id: pill
        visible: root.hasContent
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        implicitHeight: Theme.pillHeight - 2
        width: Math.min(root.width, appLabel.implicitWidth + Theme.pillPaddingH)
        height: implicitHeight
        radius: Theme.pillRadius
        color: root.outputFocused ? Theme.bgFocus : Theme.bgSurface

        Behavior on color {
            ColorAnimation { duration: 120 }
        }

        Text {
            id: appLabel
            anchors.centerIn: parent
            width: Math.min(implicitWidth, Math.max(0, pill.width - Theme.pillPaddingH))
            text: root.appName
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSizeSmall
            font.weight: Font.Medium
            color: root.outputFocused ? Theme.cyan : Theme.fgMuted

            Behavior on color {
                ColorAnimation { duration: 120 }
            }
        }
    }
}
