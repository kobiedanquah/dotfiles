pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import Quickshell.Networking
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    required property WifiDevice wifiDevice
    required property var sortedNetworks
    required property bool wifiEnabled
    required property bool wifiHwEnabled
    required property bool scanning
    required property bool hasEthernet
    required property string ethernetDevice
    required property string ethernetName

    signal requestFocusReturn()
    signal ethernetDisconnected()

    property string passwordTargetSsid: ""
    property bool showPassword: false
    property string statusError: ""
    property bool connectingWithPassword: false

    readonly property bool hasPendingPrompt: passwordTargetSsid.length > 0

    function resetPrompts() {
        passwordTargetSsid = "";
        passwordInput.text = "";
        statusError = "";
        showPassword = false;
    }

    function cancelPasswordPrompt() {
        resetPrompts();
        root.requestFocusReturn();
    }

    function signalPercent(net) {
        if (!net) return 0;
        const s = net.signalStrength;
        return Math.max(0, Math.min(100, Math.round(s <= 1.0 ? s * 100 : s)));
    }

    function signalGlyph(pct) {
        if (pct >= 75) return String.fromCodePoint(0xF0928); // nf-md-wifi_strength_4
        if (pct >= 50) return String.fromCodePoint(0xF0925); // nf-md-wifi_strength_3
        if (pct >= 25) return String.fromCodePoint(0xF0922); // nf-md-wifi_strength_2
        return String.fromCodePoint(0xF091F); // nf-md-wifi_strength_1
    }

    function isSecured(net) {
        if (!net) return false;
        return net.security !== WifiSecurityType.Open
            && net.security !== WifiSecurityType.Owe
            && net.security !== WifiSecurityType.Unknown;
    }

    function securityLabel(net) {
        if (!net) return "";
        switch (net.security) {
        case WifiSecurityType.Open:
        case WifiSecurityType.Owe:
            return "Open";
        case WifiSecurityType.Sae:
        case WifiSecurityType.Wpa3SuiteB192:
            return "WPA3";
        case WifiSecurityType.Wpa2Psk:
        case WifiSecurityType.Wpa2Eap:
            return "WPA2";
        case WifiSecurityType.WpaPsk:
        case WifiSecurityType.WpaEap:
            return "WPA";
        case WifiSecurityType.StaticWep:
        case WifiSecurityType.DynamicWep:
            return "WEP";
        default:
            return "";
        }
    }

    function networkSubtitle(net) {
        if (!net) return "";
        const pct = signalPercent(net);
        if (net.state === NetworkState.Connecting || (connectingWithPassword && passwordTargetSsid === net.name)) {
            return "Connecting...";
        }
        if (net.state === NetworkState.Disconnecting) return "Disconnecting...";
        if (net.connected) return `Connected · ${pct}%`;
        const sec = securityLabel(net);
        if (net.known) return `Saved · ${pct}%`;
        return sec.length > 0 ? `${pct}% · ${sec}` : `${pct}%`;
    }

    function connectToNetwork(net) {
        if (!net) return;
        statusError = "";
        if (net.known || !isSecured(net)) {
            passwordTargetSsid = "";
            net.connect();
        } else {
            passwordTargetSsid = net.name;
            showPassword = false;
            passwordInput.text = "";
            passwordInput.forceActiveFocus();
        }
    }

    function submitPasswordConnect() {
        const ssid = root.passwordTargetSsid;
        const pass = passwordInput.text;
        if (!ssid || pass.length === 0 || nmConnectProc.running) return;
        root.statusError = "";
        root.connectingWithPassword = true;
        const args = ["nmcli", "device", "wifi", "connect", ssid, "password", pass];
        if (root.wifiDevice && root.wifiDevice.name.length > 0) {
            args.push("ifname", root.wifiDevice.name);
        }
        nmConnectProc.command = args;
        nmConnectProc.running = true;
    }

    Process {
        id: nmConnectProc
        stderr: StdioCollector {
            id: nmConnectErr
        }
        onExited: code => {
            root.connectingWithPassword = false;
            if (code === 0) {
                root.resetPrompts();
                root.requestFocusReturn();
            } else {
                const msg = (nmConnectErr.text || "").trim().split("\n")[0];
                root.statusError = msg.length > 0 ? msg : "Failed to connect (check password)";
            }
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
                text: "Wi-Fi Networks"
                font.family: Theme.fontFamily
                font.pointSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
                color: Theme.fg
            }

            Rectangle {
                visible: root.wifiDevice !== null && root.wifiEnabled
                implicitHeight: Theme.pillHeight - 2
                implicitWidth: scanLabel.implicitWidth + Theme.pillPaddingH
                radius: Theme.pillRadius
                color: root.scanning ? Theme.bgFocus : (scanArea.containsMouse ? Theme.bgSelected : Theme.bgSurface)
                border.width: root.scanning ? 1 : 0
                border.color: Theme.cyan

                Text {
                    id: scanLabel
                    anchors.centerIn: parent
                    text: root.scanning ? "Scanning..." : "Scan"
                    font.family: Theme.fontFamily
                    font.pointSize: Theme.fontSizeCaption
                    color: root.scanning ? Theme.cyan : Theme.fgMuted
                }

                MouseArea {
                    id: scanArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.wifiDevice) root.wifiDevice.scannerEnabled = !root.wifiDevice.scannerEnabled;
                    }
                }
            }
        }

        // Active Ethernet banner
        Rectangle {
            visible: root.hasEthernet
            Layout.fillWidth: true
            implicitHeight: Math.max(40, Math.round(Theme.lineHeight * 2.1 + 8))
            radius: Theme.pillRadius
            color: Theme.bgFocus
            border.width: 1
            border.color: Theme.cyan

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 8
                spacing: 8

                Text {
                    text: String.fromCodePoint(0xF0200) // nf-md-ethernet
                    font.family: Theme.monoFont
                    font.pointSize: Theme.iconPointSize
                    color: Theme.cyan
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    Text {
                        Layout.fillWidth: true
                        text: root.ethernetName || "Ethernet"
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pointSize: Theme.fontSizeSmall
                        font.weight: Font.DemiBold
                        color: Theme.fg
                    }

                    Text {
                        text: `Connected · ${root.ethernetDevice}`
                        font.family: Theme.fontFamily
                        font.pointSize: Theme.fontSizeCaption
                        color: Theme.cyan
                    }
                }

                Rectangle {
                    implicitHeight: Theme.pillHeight - 2
                    implicitWidth: ethDiscLabel.implicitWidth + Theme.pillPaddingH
                    radius: Theme.pillRadius
                    color: ethDiscArea.containsMouse ? Theme.red : Theme.bgDark

                    Text {
                        id: ethDiscLabel
                        anchors.centerIn: parent
                        text: "Disconnect"
                        font.family: Theme.fontFamily
                        font.pointSize: Theme.fontSizeCaption
                        font.weight: Font.Medium
                        color: ethDiscArea.containsMouse ? Theme.onAccent : Theme.fg
                    }

                    MouseArea {
                        id: ethDiscArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Quickshell.execDetached(["nmcli", "device", "disconnect", root.ethernetDevice]);
                            root.ethernetDisconnected();
                        }
                    }
                }
            }
        }

        // Inline Password Prompt
        Rectangle {
            visible: root.passwordTargetSsid.length > 0
            Layout.fillWidth: true
            implicitHeight: passCol.implicitHeight + 20
            radius: Theme.pillRadius
            color: Theme.bgSurface
            border.width: 1
            border.color: Theme.blue

            ColumnLayout {
                id: passCol
                anchors.fill: parent
                anchors.margins: 10
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        text: String.fromCodePoint(0xF033E) // nf-md-lock
                        font.family: Theme.monoFont
                        font.pointSize: Theme.fontSizeSmall
                        color: Theme.blue
                    }

                    Text {
                        Layout.fillWidth: true
                        text: `Connect to ${root.passwordTargetSsid}`
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pointSize: Theme.fontSizeSmall
                        font.weight: Font.DemiBold
                        color: Theme.fg
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Theme.pillHeight + 2
                    radius: Theme.pillRadius
                    color: Theme.bgDark
                    border.width: 1
                    border.color: passwordInput.activeFocus ? Theme.blue : Theme.border

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 6
                        spacing: 6

                        TextInput {
                            id: passwordInput
                            Layout.fillWidth: true
                            clip: true
                            echoMode: root.showPassword ? TextInput.Normal : TextInput.Password
                            font.family: Theme.monoFont
                            font.pointSize: Theme.fontSizeSmall
                            color: Theme.fg
                            selectionColor: Theme.blue
                            selectedTextColor: Theme.onAccent

                            Text {
                                visible: passwordInput.text.length === 0
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Wi-Fi password..."
                                font.family: Theme.fontFamily
                                font.pointSize: Theme.fontSizeSmall
                                color: Theme.fgDim
                            }

                            Keys.onReturnPressed: root.submitPasswordConnect()
                            Keys.onEnterPressed: root.submitPasswordConnect()
                            Keys.onEscapePressed: root.cancelPasswordPrompt()
                        }

                        Text {
                            text: root.showPassword ? "Hide" : "Show"
                            font.family: Theme.fontFamily
                            font.pointSize: Theme.fontSizeCaption
                            color: showPassArea.containsMouse ? Theme.fg : Theme.fgDim

                            MouseArea {
                                id: showPassArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.showPassword = !root.showPassword
                            }
                        }
                    }
                }

                Text {
                    visible: root.statusError.length > 0
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    text: root.statusError
                    font.family: Theme.fontFamily
                    font.pointSize: Theme.fontSizeCaption
                    color: Theme.red
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        implicitHeight: Theme.pillHeight - 2
                        implicitWidth: cancelPassLabel.implicitWidth + Theme.pillPaddingH
                        radius: Theme.pillRadius
                        color: cancelPassArea.containsMouse ? Theme.bgSelected : Theme.bgDark

                        Text {
                            id: cancelPassLabel
                            anchors.centerIn: parent
                            text: "Cancel"
                            font.family: Theme.fontFamily
                            font.pointSize: Theme.fontSizeCaption
                            color: Theme.fgMuted
                        }

                        MouseArea {
                            id: cancelPassArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.cancelPasswordPrompt()
                        }
                    }

                    Rectangle {
                        implicitHeight: Theme.pillHeight - 2
                        implicitWidth: submitPassLabel.implicitWidth + Theme.pillPaddingH
                        radius: Theme.pillRadius
                        opacity: (passwordInput.text.length > 0 && !root.connectingWithPassword) ? 1.0 : 0.45
                        color: submitPassArea.containsMouse ? Theme.cyan : Theme.blue

                        Text {
                            id: submitPassLabel
                            anchors.centerIn: parent
                            text: root.connectingWithPassword ? "Connecting..." : "Connect"
                            font.family: Theme.fontFamily
                            font.pointSize: Theme.fontSizeCaption
                            font.weight: Font.DemiBold
                            color: Theme.onAccent
                        }

                        MouseArea {
                            id: submitPassArea
                            anchors.fill: parent
                            enabled: passwordInput.text.length > 0 && !root.connectingWithPassword
                            hoverEnabled: enabled
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: root.submitPasswordConnect()
                        }
                    }
                }
            }
        }

        // Disabled / empty states
        Text {
            visible: root.wifiDevice !== null && !root.wifiEnabled
            Layout.fillWidth: true
            Layout.topMargin: 6
            Layout.bottomMargin: 6
            horizontalAlignment: Text.AlignHCenter
            text: root.wifiHwEnabled ? "Wi-Fi is turned off" : "Wi-Fi is disabled by hardware switch"
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSizeSmall
            color: Theme.fgDim
        }

        Text {
            visible: root.wifiDevice !== null && root.wifiEnabled && root.sortedNetworks.length === 0
            Layout.fillWidth: true
            Layout.topMargin: 6
            Layout.bottomMargin: 6
            horizontalAlignment: Text.AlignHCenter
            text: root.scanning ? "Scanning for Wi-Fi networks..." : "No Wi-Fi networks found"
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSizeSmall
            color: Theme.fgDim
        }

        // Scrollable Wi-Fi list
        Flickable {
            visible: root.wifiDevice !== null && root.wifiEnabled && root.sortedNetworks.length > 0
            Layout.fillWidth: true
            implicitHeight: Math.min(Math.round(230 * Theme.uiScale), netList.implicitHeight)
            contentHeight: netList.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: netList
                width: parent.width
                spacing: 7

                Repeater {
                    model: root.sortedNetworks

                    delegate: Rectangle {
                        id: netRow
                        required property WifiNetwork modelData
                        readonly property bool isBusy: modelData.stateChanging
                            || (root.connectingWithPassword && root.passwordTargetSsid === modelData.name)

                        Layout.fillWidth: true
                        implicitHeight: Math.max(46, Math.round(Theme.lineHeight * 2.4 + 12))
                        radius: Theme.pillRadius
                        color: modelData.connected
                            ? Theme.bgFocus
                            : (netArea.containsMouse ? Theme.bgSelected : Theme.bgSurface)
                        border.width: modelData.connected ? 1 : 0
                        border.color: Theme.blue

                        MouseArea {
                            id: netArea
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.NoButton
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 6
                            spacing: 8

                            Text {
                                text: root.signalGlyph(root.signalPercent(netRow.modelData))
                                font.family: Theme.monoFont
                                font.pointSize: Theme.iconPointSize
                                color: netRow.modelData.connected ? Theme.blue : Theme.fgMuted
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 4

                                    Text {
                                        Layout.fillWidth: true
                                        text: netRow.modelData.name
                                        elide: Text.ElideRight
                                        font.family: Theme.fontFamily
                                        font.pointSize: Theme.fontSizeSmall
                                        font.weight: netRow.modelData.connected ? Font.DemiBold : Font.Medium
                                        color: Theme.fg
                                    }

                                    Text {
                                        visible: root.isSecured(netRow.modelData)
                                        text: String.fromCodePoint(0xF033E) // nf-md-lock
                                        font.family: Theme.monoFont
                                        font.pointSize: Theme.fontSizeCaption
                                        color: Theme.fgDim
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: root.networkSubtitle(netRow.modelData)
                                    elide: Text.ElideRight
                                    font.family: Theme.fontFamily
                                    font.pointSize: Theme.fontSizeCaption
                                    color: netRow.modelData.connected ? Theme.cyan : Theme.fgDim
                                }
                            }

                            Rectangle {
                                implicitHeight: Theme.pillHeight - 2
                                implicitWidth: netActionLabel.implicitWidth + Theme.pillPaddingH
                                radius: Theme.pillRadius
                                color: {
                                    if (netRow.isBusy) return Theme.bgDark;
                                    if (netRow.modelData.connected) return netActionArea.containsMouse ? Theme.red : Theme.bgDark;
                                    return netActionArea.containsMouse ? Theme.blue : Theme.bgSelected;
                                }

                                Text {
                                    id: netActionLabel
                                    anchors.centerIn: parent
                                    text: {
                                        if (netRow.isBusy) return "...";
                                        if (netRow.modelData.connected) return "Disconnect";
                                        return "Connect";
                                    }
                                    font.family: Theme.fontFamily
                                    font.pointSize: Theme.fontSizeCaption
                                    font.weight: Font.Medium
                                    color: {
                                        if (netRow.modelData.connected && netActionArea.containsMouse) return Theme.onAccent;
                                        if (!netRow.modelData.connected && !netRow.isBusy && netActionArea.containsMouse) return Theme.onAccent;
                                        return Theme.fg;
                                    }
                                }

                                MouseArea {
                                    id: netActionArea
                                    anchors.fill: parent
                                    enabled: !netRow.isBusy
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (netRow.modelData.connected) {
                                            netRow.modelData.disconnect();
                                        } else {
                                            root.connectToNetwork(netRow.modelData);
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                visible: netRow.modelData.known && !netRow.modelData.connected && !netRow.isBusy
                                implicitWidth: Theme.pillHeight - 2
                                implicitHeight: Theme.pillHeight - 2
                                radius: Theme.pillRadius
                                color: forgetNetArea.containsMouse ? Theme.red : Theme.bgDark

                                Text {
                                    anchors.centerIn: parent
                                    text: "×"
                                    font.family: Theme.monoFont
                                    font.pointSize: Theme.fontSize
                                    font.weight: Font.Bold
                                    color: forgetNetArea.containsMouse ? Theme.onAccent : Theme.fgMuted
                                }

                                MouseArea {
                                    id: forgetNetArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: netRow.modelData.forget()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
