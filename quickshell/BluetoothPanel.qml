pragma ComponentBehavior: Bound

import Quickshell.Bluetooth
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    required property BluetoothAdapter adapter
    required property var allDevices
    required property bool btEnabled
    required property bool discovering

    function deviceBatteryPercent(dev) {
        if (!dev || !dev.batteryAvailable) return -1;
        const b = dev.battery;
        return Math.round(b <= 1.0 ? b * 100 : b);
    }

    function deviceStatusText(dev) {
        if (!dev) return "";
        if (dev.pairing) return "Pairing...";
        switch (dev.state) {
        case BluetoothDeviceState.Connecting: return "Connecting...";
        case BluetoothDeviceState.Disconnecting: return "Disconnecting...";
        case BluetoothDeviceState.Connected: {
            const pct = deviceBatteryPercent(dev);
            return pct >= 0 ? `Connected · ${pct}%` : "Connected";
        }
        default:
            return (dev.paired || dev.bonded) ? "Paired" : "Available";
        }
    }

    implicitHeight: panelCol.implicitHeight + 28
    radius: Theme.radius
    color: Theme.bg
    border.width: 1
    border.color: Theme.border

    ColumnLayout {
        id: panelCol
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10

        // Sub-panel header
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Text {
                Layout.fillWidth: true
                text: "Bluetooth Devices"
                font.family: Theme.fontFamily
                font.pointSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
                color: Theme.fg
            }

            Rectangle {
                visible: root.btEnabled
                implicitHeight: Theme.pillHeight - 2
                implicitWidth: scanLabel.implicitWidth + Theme.pillPaddingH
                radius: Theme.pillRadius
                color: root.discovering ? Theme.bgFocus : (scanArea.containsMouse ? Theme.bgSelected : Theme.bgSurface)
                border.width: root.discovering ? 1 : 0
                border.color: Theme.cyan

                Text {
                    id: scanLabel
                    anchors.centerIn: parent
                    text: root.discovering ? "Scanning..." : "Scan"
                    font.family: Theme.fontFamily
                    font.pointSize: Theme.fontSizeCaption
                    color: root.discovering ? Theme.cyan : Theme.fgMuted
                }

                MouseArea {
                    id: scanArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.adapter) root.adapter.discovering = !root.adapter.discovering;
                    }
                }
            }
        }

        // Disabled state
        Text {
            visible: !root.btEnabled
            Layout.fillWidth: true
            Layout.topMargin: 6
            Layout.bottomMargin: 6
            horizontalAlignment: Text.AlignHCenter
            text: "Bluetooth is turned off"
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSizeSmall
            color: Theme.fgDim
        }

        // Empty state
        Text {
            visible: root.btEnabled && root.allDevices.length === 0
            Layout.fillWidth: true
            Layout.topMargin: 6
            Layout.bottomMargin: 6
            horizontalAlignment: Text.AlignHCenter
            text: root.discovering ? "Searching for nearby devices..." : "No devices found. Click Scan to search."
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSizeSmall
            color: Theme.fgDim
        }

        // Device list
        Flickable {
            visible: root.btEnabled && root.allDevices.length > 0
            Layout.fillWidth: true
            implicitHeight: Math.min(Math.round(230 * Theme.uiScale), devList.implicitHeight)
            contentHeight: devList.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: devList
                width: parent.width
                spacing: 7

                Repeater {
                    model: root.allDevices

                    delegate: Rectangle {
                        id: devRow
                        required property BluetoothDevice modelData
                        readonly property bool isBusy: modelData.pairing
                            || modelData.state === BluetoothDeviceState.Connecting
                            || modelData.state === BluetoothDeviceState.Disconnecting

                        Layout.fillWidth: true
                        implicitHeight: Math.max(46, Math.round(Theme.lineHeight * 2.4 + 12))
                        radius: Theme.pillRadius
                        color: modelData.connected
                            ? Theme.bgFocus
                            : (devArea.containsMouse ? Theme.bgSelected : Theme.bgSurface)
                        border.width: modelData.connected ? 1 : 0
                        border.color: Theme.blue

                        MouseArea {
                            id: devArea
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.NoButton
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 6
                            spacing: 8

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                Text {
                                    Layout.fillWidth: true
                                    text: devRow.modelData.name || devRow.modelData.deviceName || devRow.modelData.address
                                    elide: Text.ElideRight
                                    font.family: Theme.fontFamily
                                    font.pointSize: Theme.fontSizeSmall
                                    font.weight: devRow.modelData.connected ? Font.DemiBold : Font.Medium
                                    color: Theme.fg
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: root.deviceStatusText(devRow.modelData)
                                    elide: Text.ElideRight
                                    font.family: Theme.fontFamily
                                    font.pointSize: Theme.fontSizeCaption
                                    color: devRow.modelData.connected ? Theme.cyan : Theme.fgDim
                                }
                            }

                            Rectangle {
                                implicitHeight: Theme.pillHeight - 2
                                implicitWidth: actionText.implicitWidth + Theme.pillPaddingH
                                radius: Theme.pillRadius
                                color: {
                                    if (devRow.isBusy) return Theme.bgDark;
                                    if (devRow.modelData.connected) return actionArea.containsMouse ? Theme.red : Theme.bgDark;
                                    return actionArea.containsMouse ? Theme.blue : Theme.bgSelected;
                                }

                                Text {
                                    id: actionText
                                    anchors.centerIn: parent
                                    text: {
                                        if (devRow.modelData.pairing) return "Cancel";
                                        if (devRow.isBusy) return "...";
                                        if (devRow.modelData.connected) return "Disconnect";
                                        if (devRow.modelData.paired || devRow.modelData.bonded) return "Connect";
                                        return "Pair";
                                    }
                                    font.family: Theme.fontFamily
                                    font.pointSize: Theme.fontSizeCaption
                                    font.weight: Font.Medium
                                    color: {
                                        if (devRow.modelData.connected && actionArea.containsMouse) return Theme.onAccent;
                                        if (!devRow.modelData.connected && !devRow.isBusy && actionArea.containsMouse) return Theme.onAccent;
                                        return Theme.fg;
                                    }
                                }

                                MouseArea {
                                    id: actionArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        const d = devRow.modelData;
                                        if (d.pairing) d.cancelPair();
                                        else if (d.connected) d.disconnect();
                                        else if (d.paired || d.bonded) d.connect();
                                        else d.pair();
                                    }
                                }
                            }

                            Rectangle {
                                visible: (devRow.modelData.paired || devRow.modelData.bonded) && !devRow.modelData.connected && !devRow.isBusy
                                implicitWidth: Theme.pillHeight - 2
                                implicitHeight: Theme.pillHeight - 2
                                radius: Theme.pillRadius
                                color: forgetArea.containsMouse ? Theme.red : Theme.bgDark

                                Text {
                                    anchors.centerIn: parent
                                    text: "×"
                                    font.family: Theme.monoFont
                                    font.pointSize: Theme.fontSize
                                    font.weight: Font.Bold
                                    color: forgetArea.containsMouse ? Theme.onAccent : Theme.fgMuted
                                }

                                MouseArea {
                                    id: forgetArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: devRow.modelData.forget()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
