pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts

Rectangle {
    id: root

    property bool popupOpen: false
    signal toggleRequested()
    signal closeRequested()

    // Accordion state: "", "power", "battery", "audio", "wifi", "bluetooth", "profile"
    property string activeSection: ""
    property string ethernetDevice: ""
    property string ethernetName: ""

    function toggleSection(name) {
        activeSection = (activeSection === name) ? "" : name;
    }

    // --- Network state ---
    readonly property bool wifiEnabled: Networking.wifiEnabled
    readonly property bool wifiHwEnabled: Networking.wifiHardwareEnabled
    readonly property WifiDevice wifiDevice: {
        const devs = Networking.devices ? Networking.devices.values : [];
        for (let i = 0; i < devs.length; i++) {
            if (devs[i] && devs[i].type === DeviceType.Wifi) return devs[i];
        }
        return null;
    }
    readonly property bool wifiScanning: wifiDevice !== null && wifiDevice.scannerEnabled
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
    readonly property bool hasEthernet: ethernetDevice.length > 0

    // --- Bluetooth state ---
    readonly property BluetoothAdapter btAdapter: Bluetooth.defaultAdapter
    readonly property bool btEnabled: btAdapter !== null && btAdapter.enabled
    readonly property bool btDiscovering: btAdapter !== null && btAdapter.discovering
    readonly property var btDevices: {
        const list = btAdapter && btAdapter.devices ? btAdapter.devices.values : [];
        return list.filter(d => {
            if (!d) return false;
            if (d.connected || d.paired || d.bonded || d.pairing) return true;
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
    readonly property var btConnected: btDevices.filter(d => d.connected)

    // --- Audio state ---
    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property bool hasAudio: sink !== null && sink.ready && sink.audio !== null
    readonly property bool audioMuted: hasAudio ? sink.audio.muted : false
    readonly property real audioVolume: hasAudio ? Math.max(0, sink.audio.volume) : 0
    readonly property int audioPercent: Math.round(audioVolume * 100)

    // --- Battery & Power Profiles state ---
    readonly property UPowerDevice batDevice: UPower.displayDevice
    readonly property bool hasBattery: batDevice !== null && batDevice.ready && batDevice.isLaptopBattery
    readonly property int batPercent: hasBattery ? Math.round(batDevice.percentage * 100) : 0
    readonly property bool batCharging: hasBattery && (batDevice.state === UPowerDeviceState.Charging || batDevice.state === UPowerDeviceState.PendingCharge)
    readonly property bool batFull: hasBattery && batDevice.state === UPowerDeviceState.FullyCharged
    readonly property bool batLow: hasBattery && !batCharging && !batFull && batPercent <= 20
    readonly property bool batCritical: hasBattery && !batCharging && !batFull && batPercent <= 10
    readonly property color batColor: {
        if (batCharging || batFull) return Theme.green;
        if (batCritical) return Theme.red;
        if (batLow) return Theme.yellow;
        return Theme.fg;
    }

    // --- Helpers ---
    function signalPercent(net) {
        if (!net) return 0;
        const s = net.signalStrength;
        return Math.max(0, Math.min(100, Math.round(s <= 1.0 ? s * 100 : s)));
    }

    function wifiGlyph() {
        if (hasEthernet) return String.fromCodePoint(0xF0200); // nf-md-ethernet
        if (!wifiEnabled) return String.fromCodePoint(0xF026A); // nf-md-wifi_off
        if (!connectedWifi) return String.fromCodePoint(0xF091F); // nf-md-wifi_strength_1
        const pct = signalPercent(connectedWifi);
        if (pct >= 75) return String.fromCodePoint(0xF0928);
        if (pct >= 50) return String.fromCodePoint(0xF0925);
        if (pct >= 25) return String.fromCodePoint(0xF0922);
        return String.fromCodePoint(0xF091F);
    }

    function audioGlyph() {
        if (!hasAudio || audioMuted || audioPercent === 0) return String.fromCodePoint(0xF0581);
        if (audioPercent < 34) return String.fromCodePoint(0xF057F);
        if (audioPercent < 67) return String.fromCodePoint(0xF0580);
        return String.fromCodePoint(0xF057E);
    }

    function batteryGlyph() {
        if (batCharging) return String.fromCodePoint(0xF0084);
        if (batPercent >= 95) return String.fromCodePoint(0xF0079);
        if (batPercent >= 85) return String.fromCodePoint(0xF0082);
        if (batPercent >= 75) return String.fromCodePoint(0xF0081);
        if (batPercent >= 65) return String.fromCodePoint(0xF0080);
        if (batPercent >= 55) return String.fromCodePoint(0xF007F);
        if (batPercent >= 45) return String.fromCodePoint(0xF007E);
        if (batPercent >= 35) return String.fromCodePoint(0xF007D);
        if (batPercent >= 25) return String.fromCodePoint(0xF007C);
        if (batPercent >= 15) return String.fromCodePoint(0xF007B);
        if (batPercent >= 8)  return String.fromCodePoint(0xF007A);
        return String.fromCodePoint(0xF0083);
    }

    function formatDuration(seconds) {
        if (!seconds || seconds <= 0) return "";
        const totalMinutes = Math.round(seconds / 60);
        const hours = Math.floor(totalMinutes / 60);
        const mins = totalMinutes % 60;
        return hours > 0 ? `${hours}h ${mins}m` : `${mins}m`;
    }

    function profileLabel() {
        switch (PowerProfiles.profile) {
        case PowerProfile.PowerSaver: return "Saver";
        case PowerProfile.Performance: return "Performance";
        default: return "Balanced";
        }
    }

    function cyclePowerProfile() {
        if (PowerProfiles.profile === PowerProfile.PowerSaver) {
            PowerProfiles.profile = PowerProfile.Balanced;
        } else if (PowerProfiles.profile === PowerProfile.Balanced) {
            PowerProfiles.profile = PowerProfiles.hasPerformanceProfile
                ? PowerProfile.Performance
                : PowerProfile.PowerSaver;
        } else {
            PowerProfiles.profile = PowerProfile.PowerSaver;
        }
    }

    function degradationText() {
        switch (PowerProfiles.degradationReason) {
        case PerformanceDegradationReason.HighTemperature: return "Performance limited: high temperature";
        case PerformanceDegradationReason.LapDetected: return "Performance limited: lap detected";
        default: return "";
        }
    }

    function combinedTooltip() {
        const parts = [];
        if (hasEthernet) parts.push(`Ethernet: ${ethernetName || ethernetDevice}`);
        else if (!wifiEnabled) parts.push("Wi-Fi Off");
        else if (connectedWifi) parts.push(`Wi-Fi: ${connectedWifi.name} (${signalPercent(connectedWifi)}%)`);
        else parts.push("Wi-Fi Disconnected");

        if (hasAudio) parts.push(audioMuted ? "Muted" : `Vol: ${audioPercent}%`);
        if (hasBattery) parts.push(`Bat: ${batPercent}%`);
        return parts.join(" · ");
    }

    function refreshEthernet() {
        if (!ethCheckProc.running) ethCheckProc.running = true;
    }

    onActiveSectionChanged: {
        if (wifiDevice) {
            wifiDevice.scannerEnabled = (popupOpen && activeSection === "wifi" && wifiEnabled);
        }
        if (btAdapter && activeSection !== "bluetooth" && btAdapter.discovering) {
            btAdapter.discovering = false;
        }
        if (activeSection !== "wifi") wifiPanel.resetPrompts();
        if (activeSection !== "power") powerPanel.resetPending();
    }

    onPopupOpenChanged: {
        if (popupOpen) {
            refreshEthernet();
        } else {
            activeSection = "";
            if (wifiDevice && wifiDevice.scannerEnabled) wifiDevice.scannerEnabled = false;
            if (btAdapter && btAdapter.discovering) btAdapter.discovering = false;
            wifiPanel.resetPrompts();
            powerPanel.resetPending();
        }
    }

    Component.onCompleted: refreshEthernet()

    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
    }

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

    Timer {
        running: true
        interval: 15000
        repeat: true
        onTriggered: root.refreshEthernet()
    }

    // --- Grouped status pill on the bar ---
    implicitHeight: Theme.pillHeight
    implicitWidth: pillRow.implicitWidth + Math.round(16 * Theme.uiScale)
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
        spacing: Math.round(8 * Theme.uiScale)

        // Network icon
        Text {
            visible: root.wifiDevice !== null || root.hasEthernet
            text: root.wifiGlyph()
            font.family: Theme.monoFont
            font.pointSize: Theme.iconPointSize
            color: {
                if (root.hasEthernet) return Theme.cyan;
                if (!root.wifiEnabled || !root.connectedWifi) return Theme.fgDim;
                return Theme.fg;
            }
        }

        // Bluetooth icon
        Text {
            visible: root.btAdapter !== null
            text: !root.btEnabled
                ? String.fromCodePoint(0xF00B2)
                : (root.btConnected.length > 0 ? String.fromCodePoint(0xF00B1) : String.fromCodePoint(0xF00AF))
            font.family: Theme.monoFont
            font.pointSize: Theme.iconPointSize
            color: !root.btEnabled ? Theme.fgDim : (root.btConnected.length > 0 ? Theme.blue : Theme.fgMuted)
        }

        // Volume icon
        Text {
            visible: root.sink !== null
            text: root.audioGlyph()
            font.family: Theme.monoFont
            font.pointSize: Theme.iconPointSize
            color: root.audioMuted ? Theme.red : (root.audioPercent > 100 ? Theme.orange : Theme.fg)
        }

        // Battery icon
        Text {
            id: barBatteryIcon
            visible: root.hasBattery
            text: root.batteryGlyph()
            font.family: Theme.monoFont
            font.pointSize: Theme.iconPointSize
            color: root.batColor

            SequentialAnimation on opacity {
                running: root.batCritical
                loops: Animation.Infinite
                NumberAnimation { to: 0.35; duration: 600; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1.0; duration: 600; easing.type: Easing.InOutSine }
                onRunningChanged: {
                    if (!running) barBatteryIcon.opacity = 1.0;
                }
            }
        }
    }

    MouseArea {
        id: pillArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton

        onClicked: root.toggleRequested()

        onWheel: wheel => {
            if (!root.hasAudio) return;
            const delta = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
            if (delta > 0 && root.sink.audio.muted) root.sink.audio.muted = false;
            const next = Math.max(0.0, Math.min(1.0, root.sink.audio.volume + delta));
            root.sink.audio.volume = Math.round(next * 100) / 100;
        }
    }

    BarTooltip {
        targetItem: root
        text: root.combinedTooltip()
        active: pillArea.containsMouse && !root.popupOpen
    }

    // --- GNOME-style Floating Control Center Popup ---
    PopupWindow {
        id: popup
        visible: root.popupOpen
        grabFocus: true
        color: "transparent"
        implicitWidth: Math.round(376 * Theme.uiScale) + 24
        implicitHeight: Math.min(Math.round(660 * Theme.uiScale), popupBody.implicitHeight + 36) + 28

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
            margins.right: -12
        }

        RectangularShadow {
            anchors.fill: popupFrame
            offset.x: 0
            offset.y: 6
            radius: popupFrame.radius
            blur: 20
            spread: 0
            color: Qt.rgba(0, 0, 0, 0.48)
            opacity: popupFrame.opacity
        }

        Rectangle {
            id: popupFrame
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            anchors.topMargin: 6
            anchors.bottomMargin: 22
            focus: true
            radius: Theme.radius
            color: Theme.bgDark
            border.width: 1
            border.color: Theme.border
            opacity: root.popupOpen ? 1.0 : 0.0

            // Subtle 1px light inner top rim
            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.topMargin: 1
                anchors.leftMargin: Theme.radius
                anchors.rightMargin: Theme.radius
                height: 1
                color: Qt.rgba(1, 1, 1, 0.08)
            }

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
                if (root.activeSection === "wifi" && wifiPanel.hasPendingPrompt) {
                    wifiPanel.cancelPasswordPrompt();
                } else if (root.activeSection === "power" && powerPanel.hasPendingConfirm) {
                    powerPanel.resetPending();
                } else if (root.activeSection !== "") {
                    root.activeSection = "";
                } else {
                    root.closeRequested();
                }
            }

            ColumnLayout {
                id: popupBody
                anchors.fill: parent
                anchors.margins: 18
                spacing: 14

                // 1. Header Row: Battery pill + Lock + Power accordion toggle
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    // Battery summary pill (click toggles telemetry details)
                    Rectangle {
                        visible: root.hasBattery
                        implicitHeight: Theme.pillHeight + 4
                        implicitWidth: batHeaderRow.implicitWidth + 16
                        radius: Theme.pillRadius
                        color: root.activeSection === "battery"
                            ? Theme.bgFocus
                            : (batHeaderArea.containsMouse ? Theme.bgSelected : Theme.bgSurface)
                        border.width: root.activeSection === "battery" ? 1 : 0
                        border.color: Theme.blue

                        RowLayout {
                            id: batHeaderRow
                            anchors.centerIn: parent
                            spacing: 6

                            Text {
                                text: root.batteryGlyph()
                                font.family: Theme.monoFont
                                font.pointSize: Theme.iconPointSize
                                color: root.batColor
                            }

                            Text {
                                text: `${root.batPercent}%`
                                font.family: Theme.monoFont
                                font.pointSize: Theme.fontSizeSmall
                                font.weight: Font.DemiBold
                                color: Theme.fg
                            }

                            Text {
                                readonly property string rem: root.batCharging
                                    ? root.formatDuration(root.batDevice.timeToFull)
                                    : (!root.batFull ? root.formatDuration(root.batDevice.timeToEmpty) : "")
                                visible: rem.length > 0
                                text: `· ${rem}`
                                font.family: Theme.fontFamily
                                font.pointSize: Theme.fontSizeCaption
                                color: Theme.fgMuted
                            }
                        }

                        MouseArea {
                            id: batHeaderArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.toggleSection("battery")
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // Lock screen button
                    Rectangle {
                        implicitWidth: Theme.pillHeight + 6
                        implicitHeight: Theme.pillHeight + 4
                        radius: Theme.pillRadius
                        color: lockArea.containsMouse ? Theme.bgSelected : Theme.bgSurface
                        scale: lockArea.pressed ? 0.94 : 1.0

                        Behavior on scale {
                            NumberAnimation { duration: 80; easing.type: Easing.OutCubic }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: String.fromCodePoint(0xF0341) // nf-md-lock_outline
                            font.family: Theme.monoFont
                            font.pointSize: Theme.iconPointSize
                            color: lockArea.containsMouse ? Theme.blue : Theme.fgMuted
                        }

                        MouseArea {
                            id: lockArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.closeRequested();
                                Quickshell.execDetached(["swaylock"]);
                            }
                        }
                    }

                    // Power menu accordion toggle
                    Rectangle {
                        implicitWidth: Theme.pillHeight + 6
                        implicitHeight: Theme.pillHeight + 4
                        radius: Theme.pillRadius
                        color: root.activeSection === "power"
                            ? Theme.bgFocus
                            : (powerBtnArea.containsMouse ? Theme.bgSelected : Theme.bgSurface)
                        border.width: root.activeSection === "power" ? 1 : 0
                        border.color: Theme.red
                        scale: powerBtnArea.pressed ? 0.94 : 1.0

                        Behavior on scale {
                            NumberAnimation { duration: 80; easing.type: Easing.OutCubic }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: String.fromCodePoint(0xF0425) // nf-md-power
                            font.family: Theme.monoFont
                            font.pointSize: Theme.iconPointSize
                            color: (root.activeSection === "power" || powerBtnArea.containsMouse) ? Theme.red : Theme.fgMuted
                        }

                        MouseArea {
                            id: powerBtnArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.toggleSection("power")
                        }
                    }
                }

                // Inline Battery Telemetry strip (when battery pill clicked)
                Rectangle {
                    visible: root.activeSection === "battery" && root.hasBattery
                    Layout.fillWidth: true
                    implicitHeight: batDetailCol.implicitHeight + 24
                    radius: Theme.radius
                    color: Theme.bg
                    border.width: 1
                    border.color: Theme.border

                    ColumnLayout {
                        id: batDetailCol
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: root.batCharging ? "Charging" : (root.batFull ? "Fully Charged" : "Discharging")
                                font.family: Theme.fontFamily
                                font.pointSize: Theme.fontSizeSmall
                                font.weight: Font.DemiBold
                                color: Theme.fg
                            }
                            Item { Layout.fillWidth: true }
                            Text {
                                visible: root.batDevice.changeRate > 0.05
                                text: `${root.batDevice.changeRate.toFixed(1)} W`
                                font.family: Theme.monoFont
                                font.pointSize: Theme.fontSizeCaption
                                color: Theme.cyan
                            }
                            Text {
                                visible: root.batDevice.healthSupported && root.batDevice.healthPercentage > 0
                                text: {
                                    const h = root.batDevice.healthPercentage;
                                    const pct = Math.round(h <= 1.0 ? h * 100 : h);
                                    return `· Health ${pct}%`;
                                }
                                font.family: Theme.monoFont
                                font.pointSize: Theme.fontSizeCaption
                                color: Theme.fgDim
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 6
                            radius: 3
                            color: Theme.bgSurface

                            Rectangle {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: Math.round(parent.width * Math.min(100, Math.max(0, root.batPercent)) / 100)
                                radius: 3
                                color: root.batColor
                            }
                        }
                    }
                }

                // Inline Power & Session Panel (when power button clicked)
                PowerPanel {
                    id: powerPanel
                    visible: root.activeSection === "power"
                    Layout.fillWidth: true
                    onActionExecuted: root.closeRequested()
                }

                // 2. Always-visible Volume & Brightness Sliders
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    // Master Volume row
                    RowLayout {
                        visible: root.sink !== null
                        Layout.fillWidth: true
                        spacing: 10

                        Rectangle {
                            implicitWidth: Theme.pillHeight + 2
                            implicitHeight: Theme.pillHeight + 2
                            radius: Theme.pillRadius
                            color: volMuteArea.containsMouse ? Theme.bgSelected : Theme.bgSurface

                            Text {
                                anchors.centerIn: parent
                                text: root.audioGlyph()
                                font.family: Theme.monoFont
                                font.pointSize: Theme.iconPointSize
                                color: root.audioMuted ? Theme.red : Theme.blue
                            }

                            MouseArea {
                                id: volMuteArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (root.hasAudio) root.sink.audio.muted = !root.sink.audio.muted;
                                }
                            }
                        }

                        VolumeSlider {
                            Layout.fillWidth: true
                            value: root.audioVolume
                            maxValue: 1.0
                            muted: root.audioMuted
                            accentColor: Theme.blue
                            onMoved: newValue => {
                                if (!root.hasAudio) return;
                                if (newValue > 0 && root.sink.audio.muted) root.sink.audio.muted = false;
                                root.sink.audio.volume = newValue;
                            }
                        }

                        Text {
                            Layout.preferredWidth: Math.round(38 * Theme.uiScale)
                            horizontalAlignment: Text.AlignRight
                            text: `${root.audioPercent}%`
                            font.family: Theme.monoFont
                            font.pointSize: Theme.fontSizeCaption
                            color: root.audioMuted ? Theme.red : Theme.fgMuted
                        }

                        // Expand Audio Mixer accordion button
                        Rectangle {
                            implicitWidth: Theme.pillHeight + 2
                            implicitHeight: Theme.pillHeight + 2
                            radius: Theme.pillRadius
                            color: root.activeSection === "audio"
                                ? Theme.bgFocus
                                : (audioExpArea.containsMouse ? Theme.bgSelected : Theme.bgSurface)
                            border.width: root.activeSection === "audio" ? 1 : 0
                            border.color: Theme.blue

                            Text {
                                anchors.centerIn: parent
                                text: root.activeSection === "audio" ? "⌄" : "›"
                                font.family: Theme.monoFont
                                font.pointSize: Theme.fontSize
                                font.weight: Font.Bold
                                color: root.activeSection === "audio" ? Theme.blue : Theme.fgMuted
                            }

                            MouseArea {
                                id: audioExpArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.toggleSection("audio")
                            }
                        }
                    }

                    // Inline Audio Mixer Accordion
                    AudioPanel {
                        id: audioPanel
                        visible: root.activeSection === "audio"
                        Layout.fillWidth: true
                    }

                    // Display Brightness row
                    RowLayout {
                        visible: Brightness.available
                        Layout.fillWidth: true
                        spacing: 10

                        Rectangle {
                            implicitWidth: Theme.pillHeight + 2
                            implicitHeight: Theme.pillHeight + 2
                            radius: Theme.pillRadius
                            color: Theme.bgSurface

                            Text {
                                anchors.centerIn: parent
                                text: String.fromCodePoint(0xF00DF) // nf-md-brightness_6
                                font.family: Theme.monoFont
                                font.pointSize: Theme.iconPointSize
                                color: Theme.blue
                            }
                        }

                        VolumeSlider {
                            Layout.fillWidth: true
                            value: Brightness.value
                            maxValue: 1.0
                            stepSize: 0.05
                            accentColor: Theme.blue
                            onMoved: newVal => Brightness.setBrightness(newVal)
                        }

                        Text {
                            Layout.preferredWidth: Math.round(38 * Theme.uiScale)
                            horizontalAlignment: Text.AlignRight
                            text: `${Brightness.percent}%`
                            font.family: Theme.monoFont
                            font.pointSize: Theme.fontSizeCaption
                            color: Theme.fgMuted
                        }

                        // Spacer aligning with audio expand button
                        Item {
                            visible: root.sink !== null
                            implicitWidth: Theme.pillHeight + 2
                            implicitHeight: 1
                        }
                    }
                }

                // 3. 2x2 Quick-Toggle Grid (Wi-Fi, Bluetooth, DND, Power Profile)
                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 10
                    rowSpacing: 10

                    // --- Wi-Fi Split Tile ---
                    Rectangle {
                        id: wifiTile
                        readonly property bool isOn: root.wifiEnabled || root.hasEthernet
                        readonly property bool isConnected: root.connectedWifi !== null || root.hasEthernet
                        readonly property bool expanded: root.activeSection === "wifi"

                        Layout.fillWidth: true
                        implicitHeight: Math.max(48, Math.round(Theme.lineHeight * 2.4 + 12))
                        radius: 10
                        color: isConnected ? Theme.blue : (isOn ? Theme.bgFocus : Theme.bgSurface)
                        border.width: expanded ? 1 : 0
                        border.color: isConnected ? Theme.fg : Theme.blue
                        scale: (wifiToggleArea.pressed || wifiExpandArea.pressed) ? 0.97 : 1.0

                        Behavior on scale {
                            NumberAnimation { duration: 90; easing.type: Easing.OutCubic }
                        }

                        RowLayout {
                            anchors.fill: parent
                            spacing: 0

                            // Left toggle area
                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 4
                                    spacing: 8

                                    Text {
                                        text: root.wifiGlyph()
                                        font.family: Theme.monoFont
                                        font.pointSize: Theme.iconPointSize
                                        color: wifiTile.isConnected ? Theme.onAccent : (wifiTile.isOn ? Theme.fg : Theme.fgDim)
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 1

                                        Text {
                                            Layout.fillWidth: true
                                            text: root.hasEthernet ? "Wired" : "Wi-Fi"
                                            elide: Text.ElideRight
                                            font.family: Theme.fontFamily
                                            font.pointSize: Theme.fontSizeSmall
                                            font.weight: Font.DemiBold
                                            color: wifiTile.isConnected ? Theme.onAccent : Theme.fg
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: {
                                                if (root.connectedWifi) return root.connectedWifi.name;
                                                if (root.hasEthernet) return root.ethernetName || root.ethernetDevice;
                                                return root.wifiEnabled ? "On" : "Off";
                                            }
                                            elide: Text.ElideRight
                                            font.family: Theme.fontFamily
                                            font.pointSize: Theme.fontSizeCaption
                                            color: wifiTile.isConnected ? Theme.onAccent : Theme.fgMuted
                                            opacity: wifiTile.isConnected ? 0.85 : 1.0
                                        }
                                    }
                                }

                                MouseArea {
                                    id: wifiToggleArea
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (root.wifiDevice) Networking.wifiEnabled = !Networking.wifiEnabled;
                                    }
                                }
                            }

                            // Vertical split divider
                            Rectangle {
                                implicitWidth: 1
                                Layout.fillHeight: true
                                Layout.topMargin: 8
                                Layout.bottomMargin: 8
                                color: wifiTile.isConnected ? Qt.rgba(0, 0, 0, 0.2) : Theme.border
                            }

                            // Right expand button
                            Item {
                                implicitWidth: Math.round(28 * Theme.uiScale)
                                Layout.fillHeight: true

                                Text {
                                    anchors.centerIn: parent
                                    text: wifiTile.expanded ? "⌄" : "›"
                                    font.family: Theme.monoFont
                                    font.pointSize: Theme.fontSize
                                    font.weight: Font.Bold
                                    color: wifiTile.isConnected ? Theme.onAccent : Theme.fgMuted
                                }

                                MouseArea {
                                    id: wifiExpandArea
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.toggleSection("wifi")
                                }
                            }
                        }
                    }

                    // --- Bluetooth Split Tile ---
                    Rectangle {
                        id: btTile
                        readonly property bool isOn: root.btEnabled
                        readonly property bool isConnected: root.btEnabled && root.btConnected.length > 0
                        readonly property bool expanded: root.activeSection === "bluetooth"

                        Layout.fillWidth: true
                        implicitHeight: Math.max(48, Math.round(Theme.lineHeight * 2.4 + 12))
                        radius: 10
                        color: isConnected ? Theme.blue : (isOn ? Theme.bgFocus : Theme.bgSurface)
                        border.width: expanded ? 1 : 0
                        border.color: isConnected ? Theme.fg : Theme.blue
                        scale: (btToggleArea.pressed || btExpandArea.pressed) ? 0.97 : 1.0

                        Behavior on scale {
                            NumberAnimation { duration: 90; easing.type: Easing.OutCubic }
                        }

                        RowLayout {
                            anchors.fill: parent
                            spacing: 0

                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 4
                                    spacing: 8

                                    Text {
                                        text: !root.btEnabled
                                            ? String.fromCodePoint(0xF00B2)
                                            : (btTile.isConnected ? String.fromCodePoint(0xF00B1) : String.fromCodePoint(0xF00AF))
                                        font.family: Theme.monoFont
                                        font.pointSize: Theme.iconPointSize
                                        color: btTile.isConnected ? Theme.onAccent : (btTile.isOn ? Theme.fg : Theme.fgDim)
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 1

                                        Text {
                                            Layout.fillWidth: true
                                            text: "Bluetooth"
                                            elide: Text.ElideRight
                                            font.family: Theme.fontFamily
                                            font.pointSize: Theme.fontSizeSmall
                                            font.weight: Font.DemiBold
                                            color: btTile.isConnected ? Theme.onAccent : Theme.fg
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: {
                                                if (!root.btEnabled) return "Off";
                                                if (root.btConnected.length === 1) {
                                                    const d = root.btConnected[0];
                                                    return d.name || d.deviceName || "Connected";
                                                }
                                                if (root.btConnected.length > 1) return `${root.btConnected.length} connected`;
                                                return "On";
                                            }
                                            elide: Text.ElideRight
                                            font.family: Theme.fontFamily
                                            font.pointSize: Theme.fontSizeCaption
                                            color: btTile.isConnected ? Theme.onAccent : Theme.fgMuted
                                            opacity: btTile.isConnected ? 0.85 : 1.0
                                        }
                                    }
                                }

                                MouseArea {
                                    id: btToggleArea
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (root.btAdapter) root.btAdapter.enabled = !root.btAdapter.enabled;
                                    }
                                }
                            }

                            Rectangle {
                                implicitWidth: 1
                                Layout.fillHeight: true
                                Layout.topMargin: 8
                                Layout.bottomMargin: 8
                                color: btTile.isConnected ? Qt.rgba(0, 0, 0, 0.2) : Theme.border
                            }

                            Item {
                                implicitWidth: Math.round(28 * Theme.uiScale)
                                Layout.fillHeight: true

                                Text {
                                    anchors.centerIn: parent
                                    text: btTile.expanded ? "⌄" : "›"
                                    font.family: Theme.monoFont
                                    font.pointSize: Theme.fontSize
                                    font.weight: Font.Bold
                                    color: btTile.isConnected ? Theme.onAccent : Theme.fgMuted
                                }

                                MouseArea {
                                    id: btExpandArea
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.toggleSection("bluetooth")
                                }
                            }
                        }
                    }

                    // --- Do Not Disturb Tile ---
                    Rectangle {
                        id: dndTile
                        readonly property bool active: Notifications.dnd

                        Layout.fillWidth: true
                        implicitHeight: Math.max(48, Math.round(Theme.lineHeight * 2.4 + 12))
                        radius: 10
                        color: active ? Theme.magenta : (dndArea.containsMouse ? Theme.bgSelected : Theme.bgSurface)
                        scale: dndArea.pressed ? 0.97 : 1.0

                        Behavior on color {
                            ColorAnimation { duration: 120 }
                        }

                        Behavior on scale {
                            NumberAnimation { duration: 90; easing.type: Easing.OutCubic }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 8

                            Text {
                                text: dndTile.active ? String.fromCodePoint(0xF009B) : String.fromCodePoint(0xF009C)
                                font.family: Theme.monoFont
                                font.pointSize: Theme.iconPointSize
                                color: dndTile.active ? Theme.onAccent : Theme.fgMuted
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                Text {
                                    Layout.fillWidth: true
                                    text: "Do Not Disturb"
                                    elide: Text.ElideRight
                                    font.family: Theme.fontFamily
                                    font.pointSize: Theme.fontSizeSmall
                                    font.weight: Font.DemiBold
                                    color: dndTile.active ? Theme.onAccent : Theme.fg
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: dndTile.active ? "Silenced" : "Allowed"
                                    elide: Text.ElideRight
                                    font.family: Theme.fontFamily
                                    font.pointSize: Theme.fontSizeCaption
                                    color: dndTile.active ? Theme.onAccent : Theme.fgMuted
                                    opacity: dndTile.active ? 0.85 : 1.0
                                }
                            }
                        }

                        MouseArea {
                            id: dndArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Notifications.dnd = !Notifications.dnd
                        }
                    }

                    // --- Power Profile Split Tile ---
                    Rectangle {
                        id: profileTile
                        readonly property bool isSaver: PowerProfiles.profile === PowerProfile.PowerSaver
                        readonly property bool isPerf: PowerProfiles.profile === PowerProfile.Performance
                        readonly property bool highlighted: isSaver || isPerf
                        readonly property bool expanded: root.activeSection === "profile"

                        Layout.fillWidth: true
                        implicitHeight: Math.max(48, Math.round(Theme.lineHeight * 2.4 + 12))
                        radius: 10
                        color: isSaver ? Theme.green : (isPerf ? Theme.orange : Theme.bgSurface)
                        border.width: expanded ? 1 : 0
                        border.color: highlighted ? Theme.fg : Theme.blue
                        scale: (profileToggleArea.pressed || profileExpandArea.pressed) ? 0.97 : 1.0

                        Behavior on scale {
                            NumberAnimation { duration: 90; easing.type: Easing.OutCubic }
                        }

                        RowLayout {
                            anchors.fill: parent
                            spacing: 0

                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 4
                                    spacing: 8

                                    Text {
                                        text: root.batteryGlyph()
                                        font.family: Theme.monoFont
                                        font.pointSize: Theme.iconPointSize
                                        color: profileTile.highlighted ? Theme.onAccent : Theme.fgMuted
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 1

                                        Text {
                                            Layout.fillWidth: true
                                            text: "Power"
                                            elide: Text.ElideRight
                                            font.family: Theme.fontFamily
                                            font.pointSize: Theme.fontSizeSmall
                                            font.weight: Font.DemiBold
                                            color: profileTile.highlighted ? Theme.onAccent : Theme.fg
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: root.profileLabel()
                                            elide: Text.ElideRight
                                            font.family: Theme.fontFamily
                                            font.pointSize: Theme.fontSizeCaption
                                            color: profileTile.highlighted ? Theme.onAccent : Theme.fgMuted
                                            opacity: profileTile.highlighted ? 0.85 : 1.0
                                        }
                                    }
                                }

                                MouseArea {
                                    id: profileToggleArea
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.cyclePowerProfile()
                                }
                            }

                            Rectangle {
                                implicitWidth: 1
                                Layout.fillHeight: true
                                Layout.topMargin: 8
                                Layout.bottomMargin: 8
                                color: profileTile.highlighted ? Qt.rgba(0, 0, 0, 0.2) : Theme.border
                            }

                            Item {
                                implicitWidth: Math.round(28 * Theme.uiScale)
                                Layout.fillHeight: true

                                Text {
                                    anchors.centerIn: parent
                                    text: profileTile.expanded ? "⌄" : "›"
                                    font.family: Theme.monoFont
                                    font.pointSize: Theme.fontSize
                                    font.weight: Font.Bold
                                    color: profileTile.highlighted ? Theme.onAccent : Theme.fgMuted
                                }

                                MouseArea {
                                    id: profileExpandArea
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.toggleSection("profile")
                                }
                            }
                        }
                    }
                }

                // 4. Bottom Inline Accordions (Wi-Fi, Bluetooth, Power Profile)
                WifiPanel {
                    id: wifiPanel
                    visible: root.activeSection === "wifi"
                    Layout.fillWidth: true
                    wifiDevice: root.wifiDevice
                    sortedNetworks: root.sortedNetworks
                    wifiEnabled: root.wifiEnabled
                    wifiHwEnabled: root.wifiHwEnabled
                    scanning: root.wifiScanning
                    hasEthernet: root.hasEthernet
                    ethernetDevice: root.ethernetDevice
                    ethernetName: root.ethernetName
                    onRequestFocusReturn: popupFrame.forceActiveFocus()
                    onEthernetDisconnected: {
                        root.ethernetDevice = "";
                        root.ethernetName = "";
                    }
                }

                BluetoothPanel {
                    id: bluetoothPanel
                    visible: root.activeSection === "bluetooth"
                    Layout.fillWidth: true
                    adapter: root.btAdapter
                    allDevices: root.btDevices
                    btEnabled: root.btEnabled
                    discovering: root.btDiscovering
                }

                // Power Profile 3-way selector accordion
                Rectangle {
                    visible: root.activeSection === "profile"
                    Layout.fillWidth: true
                    implicitHeight: profCol.implicitHeight + 28
                    radius: Theme.radius
                    color: Theme.bg
                    border.width: 1
                    border.color: Theme.border

                    ColumnLayout {
                        id: profCol
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 10

                        Text {
                            text: "Power Profile"
                            font.family: Theme.fontFamily
                            font.pointSize: Theme.fontSizeSmall
                            font.weight: Font.DemiBold
                            color: Theme.fg
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Repeater {
                                model: [
                                    { label: "Saver", profile: PowerProfile.PowerSaver, accent: Theme.green, enabled: true },
                                    { label: "Balanced", profile: PowerProfile.Balanced, accent: Theme.blue, enabled: true },
                                    { label: "Performance", profile: PowerProfile.Performance, accent: Theme.orange, enabled: PowerProfiles.hasPerformanceProfile }
                                ]

                                delegate: Rectangle {
                                    id: pBtn
                                    required property var modelData
                                    readonly property bool selected: PowerProfiles.profile === modelData.profile

                                    Layout.fillWidth: true
                                    implicitHeight: Theme.pillHeight + 4
                                    radius: Theme.pillRadius
                                    opacity: modelData.enabled ? 1.0 : 0.4
                                    color: selected ? modelData.accent : (pBtnArea.containsMouse && modelData.enabled ? Theme.bgSelected : Theme.bgSurface)

                                    Text {
                                        anchors.centerIn: parent
                                        text: pBtn.modelData.label
                                        font.family: Theme.fontFamily
                                        font.pointSize: Theme.fontSizeCaption
                                        font.weight: pBtn.selected ? Font.DemiBold : Font.Normal
                                        color: pBtn.selected ? Theme.onAccent : Theme.fg
                                    }

                                    MouseArea {
                                        id: pBtnArea
                                        anchors.fill: parent
                                        enabled: pBtn.modelData.enabled
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: PowerProfiles.profile = pBtn.modelData.profile
                                    }
                                }
                            }
                        }

                        Text {
                            visible: PowerProfiles.degradationReason !== PerformanceDegradationReason.None
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            text: root.degradationText()
                            font.family: Theme.fontFamily
                            font.pointSize: Theme.fontSizeCaption
                            color: Theme.yellow
                        }
                    }
                }
            }
        }
    }
}
