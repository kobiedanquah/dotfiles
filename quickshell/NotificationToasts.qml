pragma ComponentBehavior: Bound

import Quickshell
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: toastWindow

    readonly property string screenName: screen ? screen.name : ""
    readonly property bool isTargetScreen: {
        if (Niri.isOutputFocused(screenName)) return true;
        // Fallback to first screen if Niri reports no focused output
        const screens = Quickshell.screens;
        const anyFocused = screens.some(s => Niri.isOutputFocused(s.name));
        return !anyFocused && screens.length > 0 && screens[0] === screen;
    }

    visible: isTargetScreen && Notifications.popups.length > 0
    exclusionMode: ExclusionMode.Ignore
    aboveWindows: true
    color: "transparent"

    anchors {
        top: true
        right: true
    }

    margins {
        top: Theme.barHeight + Theme.barMargin * 2 + 2
        right: Math.max(0, Theme.barMargin - 8)
        left: 0
        bottom: 0
    }

    implicitWidth: Theme.popupWidthWide + 20
    implicitHeight: Math.max(1, toastCol.implicitHeight + 24)

    ColumnLayout {
        id: toastCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        anchors.topMargin: 4
        spacing: 10

        Repeater {
            model: Notifications.popups

            delegate: NotificationCard {
                required property var modelData
                Layout.fillWidth: true
                entry: modelData
                isToast: true
            }
        }
    }
}
