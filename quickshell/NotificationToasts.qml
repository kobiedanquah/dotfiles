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
        top: Theme.barHeight + Theme.barMargin * 2
        right: Theme.barMargin
        left: 0
        bottom: 0
    }

    implicitWidth: Theme.popupWidthWide
    implicitHeight: Math.max(1, toastCol.implicitHeight)

    ColumnLayout {
        id: toastCol
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 8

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
