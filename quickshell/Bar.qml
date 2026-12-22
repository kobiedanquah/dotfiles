import Quickshell
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: bar

    property string activePopup: ""

    function togglePopup(name) {
        activePopup = (activePopup === name) ? "" : name;
    }

    anchors {
        top: true
        left: true
        right: true
    }

    margins {
        top: Theme.barMargin
        left: Theme.barMargin
        right: Theme.barMargin
        bottom: 0
    }

    implicitHeight: Theme.barHeight
    color: "transparent"

    Rectangle {
        id: surface
        anchors.fill: parent
        radius: Theme.radius
        color: Theme.bgBar
        border.width: 1
        border.color: Theme.border

        Behavior on color {
            ColorAnimation { duration: 200 }
        }

        Behavior on border.color {
            ColorAnimation { duration: 200 }
        }

        // Left: Niri workspaces + active window title
        Workspaces {
            id: workspaces
            screenName: bar.screen ? bar.screen.name : ""
            anchors.left: parent.left
            anchors.leftMargin: Theme.paddingH
            anchors.verticalCenter: parent.verticalCenter
        }

        Rectangle {
            id: leftDivider
            visible: windowTitle.hasContent && windowTitle.width > 40
            anchors.left: workspaces.right
            anchors.leftMargin: Theme.paddingH
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: Math.round(Theme.pillHeight * 0.6)
            color: Theme.border
        }

        WindowTitle {
            id: windowTitle
            screenName: bar.screen ? bar.screen.name : ""
            anchors.left: leftDivider.right
            anchors.leftMargin: Theme.paddingH
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, clock.x - (workspaces.x + workspaces.implicitWidth + Theme.paddingH * 3 + 4))
            height: parent.height
        }

        // Center: Clock
        ClockWidget {
            id: clock
            anchors.centerIn: parent
        }

        // Right: System tray, Bluetooth, Sound, and Battery
        RowLayout {
            id: rightSlot
            anchors.right: parent.right
            anchors.rightMargin: Theme.paddingH
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            SystemTrayWidget {
                popupOpen: bar.activePopup === "tray"
                onOpenRequested: bar.activePopup = "tray"
                onCloseRequested: {
                    if (bar.activePopup === "tray") bar.activePopup = "";
                }
            }

            BluetoothWidget {
                popupOpen: bar.activePopup === "bluetooth"
                onToggleRequested: bar.togglePopup("bluetooth")
            }

            AudioWidget {
                popupOpen: bar.activePopup === "audio"
                onToggleRequested: bar.togglePopup("audio")
            }

            BatteryWidget {
                popupOpen: bar.activePopup === "battery"
                onToggleRequested: bar.togglePopup("battery")
            }

            NotificationWidget {
                popupOpen: bar.activePopup === "notifications"
                onToggleRequested: bar.togglePopup("notifications")
            }

            AppearanceWidget {
                popupOpen: bar.activePopup === "appearance"
                onToggleRequested: bar.togglePopup("appearance")
            }
        }
    }
}
