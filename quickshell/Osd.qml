pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts

PanelWindow {
    id: osdWindow

    WlrLayershell.namespace: "quickshell-osd"

    readonly property string screenName: screen ? screen.name : ""
    readonly property bool isTargetScreen: {
        if (Niri.isOutputFocused(screenName)) return true;
        const screens = Quickshell.screens;
        const anyFocused = screens.some(s => Niri.isOutputFocused(s.name));
        return !anyFocused && screens.length > 0 && screens[0] === screen;
    }

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property bool hasAudio: sink !== null && sink.ready && sink.audio !== null
    readonly property real sinkVol: hasAudio ? sink.audio.volume : 0
    readonly property bool sinkMuted: hasAudio ? sink.audio.muted : false

    // Suppress OSD during initial startup sync
    property bool armed: false
    property bool osdActive: false
    property string osdIcon: ""
    property string osdLabel: ""
    property real osdRatio: 0
    property color osdAccent: Theme.blue

    // Low-battery alert state (per discharge cycle, run once on primary instance)
    readonly property bool isPrimaryInstance: Quickshell.screens.length > 0 && Quickshell.screens[0] === screen
    readonly property UPowerDevice batDevice: UPower.displayDevice
    readonly property bool hasBattery: batDevice !== null && batDevice.ready && batDevice.isLaptopBattery
    readonly property int batPercent: hasBattery ? Math.round(batDevice.percentage * 100) : 100
    readonly property bool batCharging: hasBattery && (batDevice.state === UPowerDeviceState.Charging || batDevice.state === UPowerDeviceState.PendingCharge || batDevice.state === UPowerDeviceState.FullyCharged)
    property bool warnedLow: false
    property bool warnedCritical: false

    function triggerOsd(icon, label, ratio, accent) {
        if (!armed) return;
        osdIcon = icon;
        osdLabel = label;
        osdRatio = Math.max(0, Math.min(1, ratio));
        osdAccent = accent;
        osdActive = true;
        hideTimer.restart();
    }

    function showVolumeOsd() {
        if (!hasAudio) return;
        const pct = Math.round(sinkVol * 100);
        let glyph;
        if (sinkMuted || pct === 0) glyph = String.fromCodePoint(0xF0581);
        else if (pct < 34) glyph = String.fromCodePoint(0xF057F);
        else if (pct < 67) glyph = String.fromCodePoint(0xF0580);
        else glyph = String.fromCodePoint(0xF057E);

        const accent = sinkMuted ? Theme.red : (pct > 100 ? Theme.orange : Theme.blue);
        triggerOsd(glyph, sinkMuted ? "Muted" : `${pct}%`, sinkMuted ? 0 : Math.min(1.0, sinkVol), accent);
    }

    function checkBatteryAlerts() {
        if (!isPrimaryInstance || !armed || !hasBattery) return;
        if (batCharging || batPercent > 20) {
            warnedLow = false;
            warnedCritical = false;
            return;
        }
        if (batPercent <= 5 && !warnedCritical) {
            warnedCritical = true;
            warnedLow = true;
            Quickshell.execDetached([
                "notify-send", "-u", "critical", "-a", "Battery",
                `Critical Battery (${batPercent}%)`,
                "Plug in your charger immediately to avoid shutdown."
            ]);
        } else if (batPercent <= 15 && !warnedLow) {
            warnedLow = true;
            Quickshell.execDetached([
                "notify-send", "-u", "normal", "-a", "Battery",
                `Low Battery (${batPercent}%)`,
                "Consider plugging in your charger soon."
            ]);
        }
    }

    Timer {
        id: armTimer
        interval: 1200
        running: true
        repeat: false
        onTriggered: {
            osdWindow.armed = true;
            osdWindow.checkBatteryAlerts();
        }
    }

    Timer {
        id: hideTimer
        interval: 1500
        repeat: false
        onTriggered: osdWindow.osdActive = false
    }

    PwObjectTracker {
        objects: osdWindow.sink ? [osdWindow.sink] : []
    }

    onSinkVolChanged: showVolumeOsd()
    onSinkMutedChanged: showVolumeOsd()
    onBatPercentChanged: checkBatteryAlerts()
    onBatChargingChanged: checkBatteryAlerts()

    Connections {
        target: Brightness
        function onPercentChanged() {
            if (!Brightness.available) return;
            osdWindow.triggerOsd(
                String.fromCodePoint(0xF00DF), // nf-md-brightness_6
                `${Brightness.percent}%`,
                Brightness.value,
                Theme.blue
            );
        }
    }

    visible: isTargetScreen && (osdActive || pill.opacity > 0.01)
    exclusionMode: ExclusionMode.Ignore
    aboveWindows: true
    color: "transparent"

    anchors {
        bottom: true
    }

    margins {
        bottom: Math.round(56 * Theme.uiScale)
        top: 0
        left: 0
        right: 0
    }

    implicitWidth: Math.round(230 * Theme.uiScale) + 24
    implicitHeight: Math.round(44 * Theme.uiScale) + 28

    RectangularShadow {
        anchors.fill: pill
        offset.x: 0
        offset.y: 6
        radius: pill.radius
        blur: 20
        spread: 0
        color: Qt.rgba(0, 0, 0, 0.45)
        opacity: pill.opacity
    }

    Rectangle {
        id: pill
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        anchors.topMargin: 6
        anchors.bottomMargin: 22
        radius: Theme.radius
        color: Theme.bgBar
        border.width: 1
        border.color: Theme.border
        opacity: osdWindow.osdActive ? 1.0 : 0.0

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
            y: osdWindow.osdActive ? 0 : 8
            Behavior on y {
                NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
            }
        }

        Behavior on opacity {
            NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            spacing: 10

            Text {
                text: osdWindow.osdIcon
                font.family: Theme.monoFont
                font.pointSize: Theme.iconPointSize * 1.15
                color: osdWindow.osdAccent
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
                    width: Math.round(parent.width * osdWindow.osdRatio)
                    radius: 3
                    color: osdWindow.osdAccent

                    Behavior on width {
                        NumberAnimation { duration: 80; easing.type: Easing.OutCubic }
                    }
                }
            }

            Text {
                Layout.preferredWidth: Math.round(44 * Theme.uiScale)
                horizontalAlignment: Text.AlignRight
                text: osdWindow.osdLabel
                font.family: Theme.monoFont
                font.pointSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
                color: Theme.fg
            }
        }
    }
}
