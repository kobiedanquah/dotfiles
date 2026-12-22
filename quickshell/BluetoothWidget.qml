pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Bluetooth
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    property bool popupOpen: false
    signal toggleRequested()

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    readonly property bool btEnabled: adapter !== null && adapter.enabled
    readonly property bool discovering: adapter !== null && adapter.discovering

    readonly property var allDevices: {
        const list = adapter && adapter.devices ? adapter.devices.values : [];
        return list.filter(d => {
            if (!d) return false;
            if (d.connected || d.paired || d.bonded || d.pairing) return true;
            // Filter out unnamed raw MAC-address BLE beacons during scan
            const name = (d.name || d.deviceName || "").trim();
            if (name.length === 0) return false;
            const macDashed = d.address.replace(/:/g, "-");
            return name !== d.address && name !== macDashed;
        }).sort((a, b) => {
            const rank = d => d.connected ? 0 : (d.paired || d.bonded ? 1 : 2);
            const diff = rank(a) - rank(b);
            if (diff !== 0) return diff;
            return (a.name || a.address).localeCompare(b.name || b.address);
        });
    }

    readonly property var connectedDevices: allDevices.filter(d => d.connected)
    readonly property int connectedCount: connectedDevices.length

    onPopupOpenChanged: {
        if (!popupOpen && adapter && adapter.discovering) {
            adapter.discovering = false;
        }
    }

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

    visible: adapter !== null
    implicitHeight: 24
    implicitWidth: pillRow.implicitWidth + 14
    radius: Theme.pillRadius
    color: (popupOpen || pillArea.containsMouse) ? Theme.bgSelected : Theme.bgSurface
    border.width: popupOpen ? 1 : 0
    border.color: Theme.blue

    Behavior on color {
        ColorAnimation { duration: 120 }
    }

    RowLayout {
        id: pillRow
        anchors.centerIn: parent
        spacing: 5

        // Crisp drawn Bluetooth glyph (no icon font dependency)
        Canvas {
            id: btIcon
            implicitWidth: 11
            implicitHeight: 14
            Layout.alignment: Qt.AlignVCenter

            property color strokeColor: !root.btEnabled
                ? Theme.fgDim
                : (root.connectedCount > 0 ? Theme.blue : Theme.fgMuted)

            onStrokeColorChanged: requestPaint()

            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                ctx.strokeStyle = strokeColor;
                ctx.lineWidth = 1.4;
                ctx.lineCap = "round";
                ctx.lineJoin = "round";

                ctx.beginPath();
                ctx.moveTo(2.2, 4.2);
                ctx.lineTo(8.8, 9.8);
                ctx.lineTo(5.5, 12.6);
                ctx.lineTo(5.5, 1.4);
                ctx.lineTo(8.8, 4.2);
                ctx.lineTo(2.2, 9.8);
                ctx.stroke();
            }
        }

        Text {
            visible: !root.btEnabled || root.connectedCount > 0
            text: !root.btEnabled ? "Off" : String(root.connectedCount)
            font.family: Theme.monoFont
            font.pixelSize: Theme.fontSizeSmall
            font.weight: root.connectedCount > 0 ? Font.DemiBold : Font.Normal
            color: !root.btEnabled ? Theme.fgDim : Theme.blue
        }
    }

    MouseArea {
        id: pillArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton

        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                if (root.adapter) root.adapter.enabled = !root.adapter.enabled;
            } else {
                root.toggleRequested();
            }
        }
    }

    PopupWindow {
        id: popup
        visible: root.popupOpen
        color: "transparent"
        implicitWidth: 300
        implicitHeight: Math.min(420, popupBody.implicitHeight + 24)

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

                // Header: Title, Scan button, Power toggle
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: "Bluetooth"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize
                        font.weight: Font.DemiBold
                        color: Theme.fg
                    }

                    Item { Layout.fillWidth: true }

                    // Scan toggle
                    Rectangle {
                        visible: root.btEnabled
                        implicitHeight: 24
                        implicitWidth: scanLabel.implicitWidth + 14
                        radius: Theme.pillRadius
                        color: root.discovering ? Theme.bgFocus : (scanArea.containsMouse ? Theme.bgSelected : Theme.bgSurface)
                        border.width: root.discovering ? 1 : 0
                        border.color: Theme.cyan

                        Text {
                            id: scanLabel
                            anchors.centerIn: parent
                            text: root.discovering ? "Scanning..." : "Scan"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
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

                    // Power toggle pill
                    Rectangle {
                        implicitWidth: 38
                        implicitHeight: 22
                        radius: 11
                        color: root.btEnabled ? Theme.blue : Theme.bgSurface

                        Behavior on color {
                            ColorAnimation { duration: 140 }
                        }

                        Rectangle {
                            width: 16
                            height: 16
                            radius: 8
                            anchors.verticalCenter: parent.verticalCenter
                            x: root.btEnabled ? parent.width - width - 3 : 3
                            color: root.btEnabled ? Theme.bgDark : Theme.fgDim

                            Behavior on x {
                                NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.adapter) root.adapter.enabled = !root.adapter.enabled;
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: Theme.border
                }

                // Disabled state
                ColumnLayout {
                    visible: !root.btEnabled
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    Layout.bottomMargin: 8
                    spacing: 8

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "Bluetooth is turned off"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.fgDim
                    }
                }

                // Empty state when enabled
                Text {
                    visible: root.btEnabled && root.allDevices.length === 0
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    Layout.bottomMargin: 8
                    horizontalAlignment: Text.AlignHCenter
                    text: root.discovering ? "Searching for nearby devices..." : "No devices found. Click Scan to search."
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.fgDim
                }

                // Scrollable device list
                Flickable {
                    visible: root.btEnabled && root.allDevices.length > 0
                    Layout.fillWidth: true
                    implicitHeight: Math.min(300, deviceList.implicitHeight)
                    contentHeight: deviceList.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    ColumnLayout {
                        id: deviceList
                        width: parent.width
                        spacing: 6

                        Repeater {
                            model: root.allDevices

                            delegate: Rectangle {
                                id: devRow
                                required property BluetoothDevice modelData
                                readonly property bool isBusy: modelData.pairing
                                    || modelData.state === BluetoothDeviceState.Connecting
                                    || modelData.state === BluetoothDeviceState.Disconnecting

                                Layout.fillWidth: true
                                implicitHeight: 46
                                radius: Theme.pillRadius
                                color: modelData.connected
                                    ? Theme.bgFocus
                                    : (devArea.containsMouse ? Theme.bgSelected : Theme.bgSurface)
                                border.width: modelData.connected ? 1 : 0
                                border.color: Theme.blue

                                Behavior on color {
                                    ColorAnimation { duration: 100 }
                                }

                                MouseArea {
                                    id: devArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    acceptedButtons: Qt.NoButton
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 8
                                    spacing: 8

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2

                                        Text {
                                            Layout.fillWidth: true
                                            text: devRow.modelData.name || devRow.modelData.deviceName || devRow.modelData.address
                                            elide: Text.ElideRight
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeSmall
                                            font.weight: devRow.modelData.connected ? Font.DemiBold : Font.Medium
                                            color: Theme.fg
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: root.deviceStatusText(devRow.modelData)
                                            elide: Text.ElideRight
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 11
                                            color: devRow.modelData.connected ? Theme.cyan : Theme.fgDim
                                        }
                                    }

                                    // Connect / Disconnect / Pair button
                                    Rectangle {
                                        implicitHeight: 24
                                        implicitWidth: actionText.implicitWidth + 14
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
                                            font.pixelSize: 11
                                            font.weight: Font.Medium
                                            color: {
                                                if (devRow.modelData.connected && actionArea.containsMouse) return Theme.bgDark;
                                                if (!devRow.modelData.connected && !devRow.isBusy && actionArea.containsMouse) return Theme.bgDark;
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
                                                if (d.pairing) {
                                                    d.cancelPair();
                                                } else if (d.connected) {
                                                    d.disconnect();
                                                } else if (d.paired || d.bonded) {
                                                    d.connect();
                                                } else {
                                                    d.pair();
                                                }
                                            }
                                        }
                                    }

                                    // Forget button for paired/disconnected devices
                                    Rectangle {
                                        visible: (devRow.modelData.paired || devRow.modelData.bonded) && !devRow.modelData.connected && !devRow.isBusy
                                        implicitWidth: 24
                                        implicitHeight: 24
                                        radius: Theme.pillRadius
                                        color: forgetArea.containsMouse ? Theme.red : Theme.bgDark

                                        Text {
                                            anchors.centerIn: parent
                                            text: "×"
                                            font.family: Theme.monoFont
                                            font.pixelSize: 13
                                            font.weight: Font.Bold
                                            color: forgetArea.containsMouse ? Theme.bgDark : Theme.fgMuted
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
    }
}
