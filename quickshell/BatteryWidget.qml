pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Services.UPower
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    property bool popupOpen: false
    signal toggleRequested()

    readonly property UPowerDevice device: UPower.displayDevice
    readonly property bool hasBattery: device !== null && device.ready && device.isLaptopBattery
    readonly property int percent: hasBattery ? Math.round(device.percentage * 100) : 0
    readonly property bool isCharging: hasBattery && (device.state === UPowerDeviceState.Charging || device.state === UPowerDeviceState.PendingCharge)
    readonly property bool isFull: hasBattery && device.state === UPowerDeviceState.FullyCharged
    readonly property bool isLow: hasBattery && !isCharging && !isFull && percent <= 20
    readonly property bool isCritical: hasBattery && !isCharging && !isFull && percent <= 10

    readonly property color levelColor: {
        if (isCharging || isFull) return Theme.green;
        if (isCritical) return Theme.red;
        if (isLow) return Theme.yellow;
        return Theme.fg;
    }

    readonly property color profileDotColor: {
        if (PowerProfiles.profile === PowerProfile.PowerSaver) return Theme.green;
        if (PowerProfiles.profile === PowerProfile.Performance) return Theme.orange;
        return "transparent";
    }

    function formatDuration(seconds) {
        if (!seconds || seconds <= 0) return "--";
        const totalMinutes = Math.round(seconds / 60);
        const hours = Math.floor(totalMinutes / 60);
        const mins = totalMinutes % 60;
        if (hours > 0) return `${hours}h ${mins}m`;
        return `${mins}m`;
    }

    function stateLabel() {
        if (!hasBattery) return "AC Power";
        switch (device.state) {
        case UPowerDeviceState.Charging: return "Charging";
        case UPowerDeviceState.Discharging: return "Discharging";
        case UPowerDeviceState.FullyCharged: return "Fully Charged";
        case UPowerDeviceState.PendingCharge: return "Pending Charge";
        case UPowerDeviceState.PendingDischarge: return "Pending Discharge";
        case UPowerDeviceState.Empty: return "Empty";
        default: return "Battery";
        }
    }

    function degradationText() {
        switch (PowerProfiles.degradationReason) {
        case PerformanceDegradationReason.HighTemperature: return "Performance limited: high temperature";
        case PerformanceDegradationReason.LapDetected: return "Performance limited: lap detected";
        default: return "";
        }
    }

    visible: hasBattery
    implicitHeight: 24
    implicitWidth: row.implicitWidth + 14
    radius: Theme.pillRadius
    color: (popupOpen || mouseArea.containsMouse) ? Theme.bgSelected : Theme.bgSurface
    border.width: popupOpen ? 1 : 0
    border.color: Theme.blue

    Behavior on color {
        ColorAnimation { duration: 120 }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 6

        // Drawn battery icon
        Item {
            implicitWidth: 20
            implicitHeight: 11
            Layout.alignment: Qt.AlignVCenter

            Rectangle {
                id: shell
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: 17
                height: 11
                radius: 2
                color: "transparent"
                border.width: 1
                border.color: root.levelColor

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.margins: 2
                    width: Math.max(0, Math.round((parent.width - 4) * Math.min(100, Math.max(0, root.percent)) / 100))
                    radius: 1
                    color: root.levelColor

                    Behavior on width {
                        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                    }
                }
            }

            // Battery terminal nub
            Rectangle {
                anchors.left: shell.right
                anchors.leftMargin: 1
                anchors.verticalCenter: parent.verticalCenter
                width: 2
                height: 5
                radius: 1
                color: root.levelColor
            }
        }

        Text {
            text: (root.isCharging ? "+" : "") + `${root.percent}%`
            font.family: Theme.monoFont
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.Medium
            color: root.isCritical ? Theme.red : (root.isLow ? Theme.yellow : Theme.fg)
        }

        // Subtle power profile dot when not on Balanced
        Rectangle {
            visible: PowerProfiles.profile !== PowerProfile.Balanced
            implicitWidth: 6
            implicitHeight: 6
            radius: 3
            color: root.profileDotColor
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggleRequested()
    }

    PopupWindow {
        id: popup
        visible: root.popupOpen
        color: "transparent"
        implicitWidth: 256
        implicitHeight: popupBody.implicitHeight + 24

        anchor {
            item: root
            edges: Edges.Bottom | Edges.Right
            gravity: Edges.Bottom | Edges.Left
            margins.top: 8
        }

        Rectangle {
            anchors.fill: parent
            radius: Theme.radius
            color: Theme.bgDark
            border.width: 1
            border.color: Theme.border

            ColumnLayout {
                id: popupBody
                anchors.fill: parent
                anchors.margins: 12
                spacing: 10

                // Header
                RowLayout {
                    Layout.fillWidth: true

                    ColumnLayout {
                        spacing: 2
                        Text {
                            text: root.stateLabel()
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize
                            font.weight: Font.DemiBold
                            color: Theme.fg
                        }
                        Text {
                            visible: root.isCharging ? (root.device.timeToFull > 0) : (root.device.timeToEmpty > 0)
                            text: root.isCharging
                                ? `Full in ${root.formatDuration(root.device.timeToFull)}`
                                : `${root.formatDuration(root.device.timeToEmpty)} remaining`
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            color: Theme.fgMuted
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: `${root.percent}%`
                        font.family: Theme.monoFont
                        font.pixelSize: 18
                        font.weight: Font.Bold
                        color: root.levelColor
                    }
                }

                // Battery progress bar
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 6
                    radius: 3
                    color: Theme.bgSurface

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: Math.round(parent.width * Math.min(100, Math.max(0, root.percent)) / 100)
                        radius: 3
                        color: root.levelColor

                        Behavior on width {
                            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                        }
                    }
                }

                // Telemetry row (power draw & battery health)
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Text {
                        visible: root.hasBattery && root.device.changeRate > 0.05
                        text: `${root.device.changeRate.toFixed(1)} W`
                        font.family: Theme.monoFont
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.fgMuted
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        visible: root.hasBattery && root.device.healthSupported && root.device.healthPercentage > 0
                        text: {
                            const h = root.device.healthPercentage;
                            const pct = Math.round(h <= 1.0 ? h * 100 : h);
                            return `Health ${pct}%`;
                        }
                        font.family: Theme.monoFont
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.fgDim
                    }
                }

                // Divider
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: Theme.border
                }

                // Power profile switcher
                Text {
                    text: "Power Profile"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.Medium
                    color: Theme.fgMuted
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: [
                            { label: "Saver", profile: PowerProfile.PowerSaver, accent: Theme.green, enabled: true },
                            { label: "Balanced", profile: PowerProfile.Balanced, accent: Theme.blue, enabled: true },
                            { label: "Perf", profile: PowerProfile.Performance, accent: Theme.orange, enabled: PowerProfiles.hasPerformanceProfile }
                        ]

                        delegate: Rectangle {
                            id: profileBtn
                            required property var modelData
                            readonly property bool selected: PowerProfiles.profile === modelData.profile

                            Layout.fillWidth: true
                            implicitHeight: 28
                            radius: Theme.pillRadius
                            opacity: modelData.enabled ? 1.0 : 0.4
                            color: selected ? modelData.accent : (btnArea.containsMouse && modelData.enabled ? Theme.bgSelected : Theme.bgSurface)

                            Behavior on color {
                                ColorAnimation { duration: 120 }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: profileBtn.modelData.label
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSmall
                                font.weight: profileBtn.selected ? Font.DemiBold : Font.Normal
                                color: profileBtn.selected ? Theme.bgDark : Theme.fg
                            }

                            MouseArea {
                                id: btnArea
                                anchors.fill: parent
                                enabled: profileBtn.modelData.enabled
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: PowerProfiles.profile = profileBtn.modelData.profile
                            }
                        }
                    }
                }

                // Optional degradation warning
                Text {
                    visible: PowerProfiles.degradationReason !== PerformanceDegradationReason.None
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    text: root.degradationText()
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    color: Theme.yellow
                }
            }
        }
    }
}
