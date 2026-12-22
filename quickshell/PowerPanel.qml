pragma ComponentBehavior: Bound

import Quickshell
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    signal actionExecuted()

    property string pendingAction: ""
    readonly property bool hasPendingConfirm: pendingAction.length > 0

    function resetPending() {
        pendingAction = "";
    }

    function executeAction(action) {
        pendingAction = "";
        root.actionExecuted();
        switch (action) {
        case "suspend":
            Quickshell.execDetached(["systemctl", "suspend"]);
            break;
        case "logout":
            Quickshell.execDetached(["niri", "msg", "action", "quit", "--skip-confirmation"]);
            break;
        case "reboot":
            Quickshell.execDetached(["systemctl", "reboot"]);
            break;
        case "poweroff":
            Quickshell.execDetached(["systemctl", "poweroff"]);
            break;
        }
    }

    function confirmPromptText() {
        switch (pendingAction) {
        case "logout": return "Log out of Niri?";
        case "reboot": return "Restart computer?";
        case "poweroff": return "Shut down computer?";
        default: return "";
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

        // Confirmation prompt for destructive actions
        ColumnLayout {
            visible: root.pendingAction.length > 0
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: root.confirmPromptText()
                horizontalAlignment: Text.AlignHCenter
                font.family: Theme.fontFamily
                font.pointSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
                color: Theme.fg
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Theme.pillHeight + 2
                    radius: Theme.pillRadius
                    color: cancelArea.containsMouse ? Theme.bgSelected : Theme.bgSurface

                    Text {
                        anchors.centerIn: parent
                        text: "Cancel"
                        font.family: Theme.fontFamily
                        font.pointSize: Theme.fontSizeSmall
                        color: Theme.fgMuted
                    }

                    MouseArea {
                        id: cancelArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.pendingAction = ""
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Theme.pillHeight + 2
                    radius: Theme.pillRadius
                    color: confirmArea.containsMouse ? Theme.orange : Theme.red

                    Text {
                        anchors.centerIn: parent
                        text: "Confirm"
                        font.family: Theme.fontFamily
                        font.pointSize: Theme.fontSizeSmall
                        font.weight: Font.DemiBold
                        color: Theme.onAccent
                    }

                    MouseArea {
                        id: confirmArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.executeAction(root.pendingAction)
                    }
                }
            }
        }

        // 2x2 session action grid
        GridLayout {
            visible: root.pendingAction.length === 0
            Layout.fillWidth: true
            columns: 2
            columnSpacing: 8
            rowSpacing: 8

            Repeater {
                model: [
                    { id: "suspend", label: "Suspend", icon: String.fromCodePoint(0xF0904), accent: Theme.cyan, confirm: false },
                    { id: "logout", label: "Log Out", icon: String.fromCodePoint(0xF0343), accent: Theme.yellow, confirm: true },
                    { id: "reboot", label: "Reboot", icon: String.fromCodePoint(0xF0709), accent: Theme.orange, confirm: true },
                    { id: "poweroff", label: "Shut Down", icon: String.fromCodePoint(0xF0425), accent: Theme.red, confirm: true }
                ]

                delegate: Rectangle {
                    id: actionTile
                    required property var modelData

                    Layout.fillWidth: true
                    implicitHeight: Theme.pillHeight + 8
                    radius: Theme.pillRadius
                    color: tileArea.containsMouse ? Theme.bgSelected : Theme.bgSurface

                    Behavior on color {
                        ColorAnimation { duration: 100 }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 8

                        Text {
                            text: actionTile.modelData.icon
                            font.family: Theme.monoFont
                            font.pointSize: Theme.iconPointSize
                            color: tileArea.containsMouse ? actionTile.modelData.accent : Theme.fgMuted
                        }

                        Text {
                            Layout.fillWidth: true
                            text: actionTile.modelData.label
                            font.family: Theme.fontFamily
                            font.pointSize: Theme.fontSizeSmall
                            color: Theme.fg
                        }
                    }

                    MouseArea {
                        id: tileArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (actionTile.modelData.confirm) {
                                root.pendingAction = actionTile.modelData.id;
                            } else {
                                root.executeAction(actionTile.modelData.id);
                            }
                        }
                    }
                }
            }
        }
    }
}
