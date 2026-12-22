import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: bar

    property string activePopup: ""
    property string lastClosedPopup: ""
    property double lastClosedAt: 0

    WlrLayershell.keyboardFocus: activePopup !== "" ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    function togglePopup(name) {
        if (activePopup === name) {
            closePopup(name);
            return;
        }
        // Prevent reopen flicker if Wayland grab dismissed the same popup on this click
        if (lastClosedPopup === name && (Date.now() - lastClosedAt) < 180) {
            lastClosedPopup = "";
            return;
        }
        activePopup = name;
    }

    function openPopup(name) {
        if (lastClosedPopup === name && (Date.now() - lastClosedAt) < 180) {
            lastClosedPopup = "";
            return;
        }
        activePopup = name;
    }

    function closePopup(name) {
        if (name && activePopup !== name) return;
        if (activePopup !== "") {
            lastClosedPopup = activePopup;
            lastClosedAt = Date.now();
            activePopup = "";
        }
    }

    Connections {
        target: Niri
        function onOverviewOpenChanged() {
            if (Niri.overviewOpen && bar.activePopup !== "") {
                bar.closePopup("");
            }
        }
        function onWorkspaceSwitched() {
            if (bar.activePopup !== "") {
                bar.closePopup("");
            }
        }
    }

    Connections {
        target: Theme
        function onShellPopupToggle(name) {
            const sName = bar.screen ? bar.screen.name : "";
            const focused = Niri.isOutputFocused(sName);
            const screens = Quickshell.screens;
            const anyFocused = screens.some(s => Niri.isOutputFocused(s.name));
            if (focused || (!anyFocused && screens.length > 0 && screens[0] === bar.screen)) {
                bar.togglePopup(name);
            }
        }
        function onShellPopupsClose() {
            bar.closePopup("");
        }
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

        // Clicking empty bar space closes any open popup
        MouseArea {
            anchors.fill: parent
            enabled: bar.activePopup !== ""
            onClicked: bar.closePopup("")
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
            width: Math.max(0, centerSlot.x - (workspaces.x + workspaces.implicitWidth + Theme.paddingH * 3 + 4))
            height: parent.height
        }

        // Center: Clock + active Media controls (when playing/paused)
        RowLayout {
            id: centerSlot
            anchors.centerIn: parent
            spacing: 6

            ClockWidget {
                id: clock
                popupOpen: bar.activePopup === "calendar"
                onToggleRequested: bar.togglePopup("calendar")
                onCloseRequested: bar.closePopup("calendar")
            }

            Rectangle {
                visible: mediaWidget.visible
                implicitWidth: 1
                implicitHeight: Math.round(Theme.pillHeight * 0.6)
                color: Theme.border
            }

            MediaWidget {
                id: mediaWidget
                // Dynamically clamp media title width so narrow screens (e.g. eDP-1) never crowd
                maxTitleWidth: {
                    const leftMin = workspaces.implicitWidth + Theme.paddingH * 3 + Math.round(90 * Theme.uiScale);
                    const rightMin = rightSlot.implicitWidth + Theme.paddingH * 2;
                    const maxHalf = Math.max(0, surface.width / 2 - Math.max(leftMin, rightMin) - 12);
                    const overhead = clock.implicitWidth + Math.round(110 * Theme.uiScale);
                    return Math.max(Math.round(56 * Theme.uiScale), Math.min(Math.round(160 * Theme.uiScale), Math.floor(maxHalf * 2 - overhead)));
                }
                popupOpen: bar.activePopup === "media"
                onToggleRequested: bar.togglePopup("media")
                onCloseRequested: bar.closePopup("media")
            }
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
                onOpenRequested: bar.openPopup("tray")
                onCloseRequested: bar.closePopup("tray")
            }

            NetworkWidget {
                popupOpen: bar.activePopup === "network"
                onToggleRequested: bar.togglePopup("network")
                onCloseRequested: bar.closePopup("network")
            }

            BluetoothWidget {
                popupOpen: bar.activePopup === "bluetooth"
                onToggleRequested: bar.togglePopup("bluetooth")
                onCloseRequested: bar.closePopup("bluetooth")
            }

            AudioWidget {
                popupOpen: bar.activePopup === "audio"
                onToggleRequested: bar.togglePopup("audio")
                onCloseRequested: bar.closePopup("audio")
            }

            BatteryWidget {
                popupOpen: bar.activePopup === "battery"
                onToggleRequested: bar.togglePopup("battery")
                onCloseRequested: bar.closePopup("battery")
            }

            NotificationWidget {
                popupOpen: bar.activePopup === "notifications"
                onToggleRequested: bar.togglePopup("notifications")
                onCloseRequested: bar.closePopup("notifications")
            }

            AppearanceWidget {
                popupOpen: bar.activePopup === "appearance"
                onToggleRequested: bar.togglePopup("appearance")
                onCloseRequested: bar.closePopup("appearance")
            }

            PowerWidget {
                popupOpen: bar.activePopup === "power"
                onToggleRequested: bar.togglePopup("power")
                onCloseRequested: bar.closePopup("power")
            }
        }
    }
}
