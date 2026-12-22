pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import Quickshell.Networking
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    property bool popupOpen: false
    signal toggleRequested()
    signal closeRequested()

    property string passwordTargetSsid: ""
    property bool showPassword: false
    property string statusError: ""
    property bool connectingWithPassword: false
    property string ethernetDevice: ""
    property string ethernetName: ""

    readonly property bool wifiEnabled: Networking.wifiEnabled
    readonly property bool wifiHwEnabled: Networking.wifiHardwareEnabled

    readonly property WifiDevice wifiDevice: {
        const devs = Networking.devices ? Networking.devices.values : [];
        for (let i = 0; i < devs.length; i++) {
            if (devs[i] && devs[i].type === DeviceType.Wifi) {
                return devs[i];
            }
        }
        return null;
    }

    readonly property bool scanning: wifiDevice !== null && wifiDevice.scannerEnabled

    // Deduplicate networks by SSID (keeping connected or strongest AP) and sort nicely
    readonly property var sortedNetworks: {
        if (!wifiDevice || !wifiDevice.networks) return [];
        const raw = wifiDevice.networks.values;
        const byName = {};
        for (let i = 0; i < raw.length; i++) {
            const net = raw[i];
            if (!net || !net.name || net.name.trim().length === 0) continue;
            const prev = byName[net.name];
            if (!prev
                || (net.connected && !prev.connected)
                || (net.connected === prev.connected && net.signalStrength > prev.signalStrength)) {
                byName[net.name] = net;
            }
        }
        const list = [];
        for (const k in byName) list.push(byName[k]);
        return list.sort((a, b) => {
            if (a.connected !== b.connected) return a.connected ? -1 : 1;
            if (a.stateChanging !== b.stateChanging) return a.stateChanging ? -1 : 1;
            if (a.known !== b.known) return a.known ? -1 : 1;
            return b.signalStrength - a.signalStrength;
        });
    }

    readonly property WifiNetwork connectedWifi: {
        for (let i = 0; i < sortedNetworks.length; i++) {
            if (sortedNetworks[i].connected) return sortedNetworks[i];
        }
        return null;
    }

    readonly property bool isWifiConnecting: wifiDevice !== null
        && (wifiDevice.state === DeviceConnectionState.Connecting
            || wifiDevice.state === DeviceConnectionState.Disconnecting)

    readonly property bool hasEthernet: ethernetDevice.length > 0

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

    function cancelPasswordPrompt() {
        passwordTargetSsid = "";
        passwordInput.text = "";
        statusError = "";
        popupFrame.forceActiveFocus();
    }

    function refreshEthernet() {
        if (!ethCheckProc.running) ethCheckProc.running = true;
    }

    onPopupOpenChanged: {
        if (popupOpen) {
            statusError = "";
            refreshEthernet();
            if (wifiDevice && wifiEnabled) wifiDevice.scannerEnabled = true;
        } else {
            passwordTargetSsid = "";
            passwordInput.text = "";
            statusError = "";
            if (wifiDevice && wifiDevice.scannerEnabled) {
                wifiDevice.scannerEnabled = false;
            }
        }
    }

    Component.onCompleted: refreshEthernet()

    // Check active wired Ethernet connection (Quickshell.Networking exposes Wi-Fi devices only)
    Process {
        id: ethCheckProc
        command: ["nmcli", "-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device"]
        stdout: StdioCollector {
            onStreamFinished: {
                let dev = "";
                let conn = "";
                const lines = text.split("\n");
                for (let i = 0; i < lines.length; i++) {
                    const parts = lines[i].trim().split(":");
                    if (parts.length >= 4 && parts[1] === "ethernet" && parts[2] === "connected") {
                        dev = parts[0];
                        conn = parts.slice(3).join(":");
                        break;
                    }
                }
                root.ethernetDevice = dev;
                root.ethernetName = conn;
            }
        }
    }

    // Periodic lightweight Ethernet check (in case cable is plugged/unplugged while popup is closed)
    Timer {
        running: true
        interval: 15000
        repeat: true
        onTriggered: root.refreshEthernet()
    }

    // Connect to new password-protected Wi-Fi via nmcli
    Process {
        id: nmConnectProc
        stderr: StdioCollector {
            id: nmConnectErr
        }
        onExited: code => {
            root.connectingWithPassword = false;
            if (code === 0) {
                root.passwordTargetSsid = "";
                passwordInput.text = "";
                root.statusError = "";
                popupFrame.forceActiveFocus();
            } else {
                const msg = (nmConnectErr.text || "").trim().split("\n")[0];
                root.statusError = msg.length > 0 ? msg : "Failed to connect (check password)";
            }
        }
    }

    visible: wifiDevice !== null || hasEthernet
    implicitHeight: Theme.pillHeight
    implicitWidth: pillRow.implicitWidth + Math.round(12 * Theme.uiScale)
    radius: Theme.pillRadius
    color: (popupOpen || pillArea.containsMouse) ? Theme.bgSelected : "transparent"
    border.width: popupOpen ? 1 : 0
    border.color: Theme.blue

    Behavior on color {
        ColorAnimation { duration: 120 }
    }

    RowLayout {
        id: pillRow
        anchors.centerIn: parent
        spacing: 4

        // Nerd Font Material Design Network glyph
        Text {
            text: {
                if (root.hasEthernet) return String.fromCodePoint(0xF0200); // nf-md-ethernet
                if (!root.wifiEnabled) return String.fromCodePoint(0xF026A); // nf-md-wifi_off
                if (root.connectedWifi) return root.signalGlyph(root.signalPercent(root.connectedWifi));
                return String.fromCodePoint(0xF091F); // nf-md-wifi_strength_1 (disconnected)
            }
            font.family: Theme.monoFont
            font.pointSize: Theme.iconPointSize
            color: {
                if (root.hasEthernet) return Theme.cyan;
                if (!root.wifiEnabled) return Theme.fgDim;
                if (root.isWifiConnecting) return Theme.blue;
                if (root.connectedWifi) return Theme.fg;
                return Theme.fgDim;
            }

            Behavior on color {
                ColorAnimation { duration: 120 }
            }
        }
    }

    function tooltipText() {
        if (hasEthernet) return `Ethernet: ${ethernetName || ethernetDevice}`;
        if (!wifiEnabled) return "Wi-Fi Off";
        if (connectedWifi) return `Wi-Fi: ${connectedWifi.name} · ${signalPercent(connectedWifi)}%`;
        return "Wi-Fi Disconnected";
    }

    MouseArea {
        id: pillArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton

        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                if (root.wifiDevice) Networking.wifiEnabled = !Networking.wifiEnabled;
            } else {
                root.toggleRequested();
            }
        }
    }

    BarTooltip {
        targetItem: root
        text: root.tooltipText()
        active: pillArea.containsMouse && !root.popupOpen
    }

    PopupWindow {
        id: popup
        visible: root.popupOpen
        grabFocus: true
        color: "transparent"
        implicitWidth: Theme.popupWidth
        implicitHeight: Math.min(Math.round(460 * Theme.uiScale), popupBody.implicitHeight + 24)

        onVisibleChanged: {
            if (visible) {
                popupFrame.forceActiveFocus();
            } else if (root.popupOpen) {
                root.closeRequested();
            }
        }

        anchor {
            item: root
            edges: Edges.Bottom | Edges.Right
            gravity: Edges.Bottom | Edges.Left
            margins.top: 8
        }

        Rectangle {
            id: popupFrame
            anchors.fill: parent
            focus: true
            radius: Theme.radius
            color: Theme.bgDark
            border.width: 1
            border.color: Theme.border
            opacity: root.popupOpen ? 1.0 : 0.0

            transform: Translate {
                y: root.popupOpen ? 0 : -6
                Behavior on y {
                    NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
                }
            }

            Behavior on opacity {
                NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
            }

            Keys.onEscapePressed: {
                if (root.passwordTargetSsid.length > 0) {
                    root.cancelPasswordPrompt();
                } else {
                    root.closeRequested();
                }
            }

            ColumnLayout {
                id: popupBody
                anchors.fill: parent
                anchors.margins: 12
                spacing: 10

                // Header: Title + Scan toggle + Wi-Fi power switch
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1

                        Text {
                            text: "Network"
                            font.family: Theme.fontFamily
                            font.pointSize: Theme.fontSize
                            font.weight: Font.DemiBold
                            color: Theme.fg
                        }

                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: {
                                if (root.connectedWifi) return root.connectedWifi.name;
                                if (root.hasEthernet) return root.ethernetName || "Wired";
                                return root.wifiEnabled ? "Disconnected" : "Wi-Fi Off";
                            }
                            font.family: Theme.fontFamily
                            font.pointSize: Theme.fontSizeCaption
                            color: (root.connectedWifi || root.hasEthernet) ? Theme.cyan : Theme.fgDim
                        }
                    }

                    // Scan toggle
                    Rectangle {
                        visible: root.wifiDevice !== null && root.wifiEnabled
                        implicitHeight: Theme.pillHeight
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

                    // Wi-Fi power switch
                    Rectangle {
                        visible: root.wifiDevice !== null
                        implicitWidth: 38
                        implicitHeight: 22
                        radius: 11
                        color: root.wifiEnabled ? Theme.blue : Theme.bgSurface

                        Behavior on color {
                            ColorAnimation { duration: 140 }
                        }

                        Rectangle {
                            width: 16
                            height: 16
                            radius: 8
                            anchors.verticalCenter: parent.verticalCenter
                            x: root.wifiEnabled ? parent.width - width - 3 : 3
                            color: root.wifiEnabled ? Theme.onAccent : Theme.fgDim

                            Behavior on x {
                                NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: Theme.border
                }

                // Active Ethernet card (when wired cable is connected)
                Rectangle {
                    visible: root.hasEthernet
                    Layout.fillWidth: true
                    implicitHeight: Math.max(40, Math.round(Theme.lineHeight * 2.2 + 8))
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
                            implicitHeight: Theme.pillHeight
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
                                    root.ethernetDevice = "";
                                    root.ethernetName = "";
                                }
                            }
                        }
                    }
                }

                // Inline Password Prompt (for new secured Wi-Fi networks)
                Rectangle {
                    visible: root.passwordTargetSsid.length > 0
                    Layout.fillWidth: true
                    implicitHeight: passCol.implicitHeight + 16
                    radius: Theme.pillRadius
                    color: Theme.bgSurface
                    border.width: 1
                    border.color: Theme.blue

                    ColumnLayout {
                        id: passCol
                        anchors.fill: parent
                        anchors.margins: 8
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
                            implicitHeight: Theme.pillHeight + 4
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
                                implicitHeight: Theme.pillHeight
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
                                implicitHeight: Theme.pillHeight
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

                // Wi-Fi disabled state
                Text {
                    visible: root.wifiDevice !== null && !root.wifiEnabled
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    Layout.bottomMargin: 8
                    horizontalAlignment: Text.AlignHCenter
                    text: root.wifiHwEnabled ? "Wi-Fi is turned off" : "Wi-Fi is disabled by hardware switch"
                    font.family: Theme.fontFamily
                    font.pointSize: Theme.fontSizeSmall
                    color: Theme.fgDim
                }

                // Empty scan state
                Text {
                    visible: root.wifiDevice !== null && root.wifiEnabled && root.sortedNetworks.length === 0
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    Layout.bottomMargin: 8
                    horizontalAlignment: Text.AlignHCenter
                    text: root.scanning ? "Scanning for Wi-Fi networks..." : "No Wi-Fi networks found"
                    font.family: Theme.fontFamily
                    font.pointSize: Theme.fontSizeSmall
                    color: Theme.fgDim
                }

                // Scrollable Wi-Fi networks list
                Flickable {
                    visible: root.wifiDevice !== null && root.wifiEnabled && root.sortedNetworks.length > 0
                    Layout.fillWidth: true
                    implicitHeight: Math.min(Math.round(300 * Theme.uiScale), netList.implicitHeight)
                    contentHeight: netList.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    ColumnLayout {
                        id: netList
                        width: parent.width
                        spacing: 6

                        Repeater {
                            model: root.sortedNetworks

                            delegate: Rectangle {
                                id: netRow
                                required property WifiNetwork modelData
                                readonly property bool isBusy: modelData.stateChanging
                                    || (root.connectingWithPassword && root.passwordTargetSsid === modelData.name)

                                Layout.fillWidth: true
                                implicitHeight: Math.max(46, Math.round(Theme.lineHeight * 2.5 + 10))
                                radius: Theme.pillRadius
                                color: modelData.connected
                                    ? Theme.bgFocus
                                    : (netArea.containsMouse ? Theme.bgSelected : Theme.bgSurface)
                                border.width: modelData.connected ? 1 : 0
                                border.color: Theme.blue

                                Behavior on color {
                                    ColorAnimation { duration: 100 }
                                }

                                MouseArea {
                                    id: netArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    acceptedButtons: Qt.NoButton
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 8
                                    spacing: 8

                                    // Signal strength icon
                                    Text {
                                        text: root.signalGlyph(root.signalPercent(netRow.modelData))
                                        font.family: Theme.monoFont
                                        font.pointSize: Theme.iconPointSize
                                        color: netRow.modelData.connected ? Theme.blue : Theme.fgMuted
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2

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

                                    // Connect / Disconnect button
                                    Rectangle {
                                        implicitHeight: Theme.pillHeight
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

                                    // Forget button for saved disconnected networks
                                    Rectangle {
                                        visible: netRow.modelData.known && !netRow.modelData.connected && !netRow.isBusy
                                        implicitWidth: Theme.pillHeight
                                        implicitHeight: Theme.pillHeight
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
    }
}
