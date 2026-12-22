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

    Item {
        id: surface
        anchors.fill: parent

        // Clicking transparent space between islands closes any open popup
        MouseArea {
            anchors.fill: parent
            enabled: bar.activePopup !== ""
            onClicked: bar.closePopup("")
        }

        // --- Left Island: Workspaces + Active App ---
        Rectangle {
            id: leftIsland
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            height: parent.height
            implicitWidth: leftContent.implicitWidth + Theme.paddingH * 2
            radius: Theme.radius
            color: Theme.bgBar

            Behavior on implicitWidth {
                NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
            }

            // Subtle top inner rim highlight
            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: Theme.radius
                anchors.rightMargin: Theme.radius
                height: 1
                color: Qt.rgba(1, 1, 1, 0.06)
            }

            RowLayout {
                id: leftContent
                anchors.left: parent.left
                anchors.leftMargin: Theme.paddingH
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.paddingH

                Workspaces {
                    id: workspaces
                    screenName: bar.screen ? bar.screen.name : ""
                }

                Rectangle {
                    id: leftDivider
                    visible: windowTitle.hasContent && windowTitle.maxAllowedWidth > 40
                    implicitWidth: 1
                    implicitHeight: Math.round(Theme.pillHeight * 0.6)
                    color: Theme.border
                }

                WindowTitle {
                    id: windowTitle
                    screenName: bar.screen ? bar.screen.name : ""
                    readonly property int maxAllowedWidth: Math.max(0, centerIsland.x - (workspaces.implicitWidth + Theme.paddingH * 4 + 16))
                    visible: hasContent && maxAllowedWidth > 40
                    Layout.preferredWidth: Math.min(implicitWidth, maxAllowedWidth)
                    Layout.maximumWidth: maxAllowedWidth
                    Layout.preferredHeight: Theme.barHeight
                }
            }
        }

        // --- Center Island: Clock + Active Media ---
        Rectangle {
            id: centerIsland
            anchors.centerIn: parent
            height: parent.height
            implicitWidth: centerSlot.implicitWidth + Theme.paddingH * 2
            radius: Theme.radius
            color: Theme.bgBar

            Behavior on implicitWidth {
                NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
            }

            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: Theme.radius
                anchors.rightMargin: Theme.radius
                height: 1
                color: Qt.rgba(1, 1, 1, 0.06)
            }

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
                        const leftMin = workspaces.implicitWidth + Theme.paddingH * 4 + Math.round(90 * Theme.uiScale);
                        const rightMin = rightIsland.implicitWidth + 16;
                        const maxHalf = Math.max(0, surface.width / 2 - Math.max(leftMin, rightMin) - 16);
                        const overhead = clock.implicitWidth + Theme.paddingH * 2 + Math.round(120 * Theme.uiScale);
                        return Math.max(Math.round(56 * Theme.uiScale), Math.min(Math.round(160 * Theme.uiScale), Math.floor(maxHalf * 2 - overhead)));
                    }
                    popupOpen: bar.activePopup === "media"
                    onToggleRequested: bar.togglePopup("media")
                    onCloseRequested: bar.closePopup("media")
                }
            }
        }

        // --- Right Island: Tray + Notifications + Wallpapers + Control Center ---
        Rectangle {
            id: rightIsland
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: parent.height
            implicitWidth: rightSlot.implicitWidth + Theme.paddingH * 2
            radius: Theme.radius
            color: Theme.bgBar

            Behavior on implicitWidth {
                NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
            }

            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: Theme.radius
                anchors.rightMargin: Theme.radius
                height: 1
                color: Qt.rgba(1, 1, 1, 0.06)
            }

            RowLayout {
                id: rightSlot
                anchors.centerIn: parent
                spacing: 4

                SystemTrayWidget {
                    popupOpen: bar.activePopup === "tray"
                    onOpenRequested: bar.openPopup("tray")
                    onCloseRequested: bar.closePopup("tray")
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

                ControlCenter {
                    popupOpen: bar.activePopup === "controlcenter"
                    onToggleRequested: bar.togglePopup("controlcenter")
                    onCloseRequested: bar.closePopup("controlcenter")
                }
            }
        }
    }
}
