pragma ComponentBehavior: Bound

import Quickshell
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    property bool popupOpen: false
    signal toggleRequested()
    signal closeRequested()

    property string pendingAction: "" // "logout", "reboot", "poweroff"

    onPopupOpenChanged: {
        if (!popupOpen) pendingAction = "";
    }

    function executeAction(action) {
        root.closeRequested();
        switch (action) {
        case "lock":
            Quickshell.execDetached(["swaylock"]);
            break;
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

    implicitHeight: Theme.pillHeight
    implicitWidth: pillRow.implicitWidth + Math.round(12 * Theme.uiScale)
    radius: Theme.pillRadius
    color: (popupOpen || pillArea.containsMouse) ? Theme.bgSelected : "transparent"
    border.width: popupOpen ? 1 : 0
    border.color: Theme.red

    Behavior on color {
        ColorAnimation { duration: 120 }
    }

    RowLayout {
        id: pillRow
        anchors.centerIn: parent

        Text {
            text: String.fromCodePoint(0xF0425) // nf-md-power
            font.family: Theme.monoFont
            font.pointSize: Theme.iconPointSize
            color: (root.popupOpen || pillArea.containsMouse) ? Theme.red : Theme.fgMuted

            Behavior on color {
                ColorAnimation { duration: 120 }
            }
        }
    }

    MouseArea {
        id: pillArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggleRequested()
    }

    BarTooltip {
        targetItem: root
        text: "Session & Power"
        active: pillArea.containsMouse && !root.popupOpen
    }

    PopupWindow {
        id: popup
        visible: root.popupOpen
        grabFocus: true
        color: "transparent"
        implicitWidth: Math.round(210 * Theme.uiScale)
        implicitHeight: popupBody.implicitHeight + 20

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
                if (root.pendingAction.length > 0) {
                    root.pendingAction = "";
                } else {
                    root.closeRequested();
                }
            }

            ColumnLayout {
                id: popupBody
                anchors.fill: parent
                anchors.margins: 10
                spacing: 5

                // Confirmation view for destructive actions
                ColumnLayout {
                    visible: root.pendingAction.length > 0
                    Layout.fillWidth: true
                    spacing: 10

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

                // Action list
                Repeater {
                    model: root.pendingAction.length === 0 ? [
                        { id: "lock", label: "Lock", icon: String.fromCodePoint(0xF0341), accent: Theme.blue, confirm: false },
                        { id: "suspend", label: "Suspend", icon: String.fromCodePoint(0xF0904), accent: Theme.cyan, confirm: false },
                        { id: "logout", label: "Log Out", icon: String.fromCodePoint(0xF0343), accent: Theme.yellow, confirm: true },
                        { id: "reboot", label: "Reboot", icon: String.fromCodePoint(0xF0709), accent: Theme.orange, confirm: true },
                        { id: "poweroff", label: "Shut Down", icon: String.fromCodePoint(0xF0425), accent: Theme.red, confirm: true }
                    ] : []

                    delegate: Rectangle {
                        id: actionRow
                        required property var modelData

                        Layout.fillWidth: true
                        implicitHeight: Theme.pillHeight + 6
                        radius: Theme.pillRadius
                        color: rowArea.containsMouse ? Theme.bgSelected : "transparent"

                        Behavior on color {
                            ColorAnimation { duration: 90 }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 10

                            Text {
                                text: actionRow.modelData.icon
                                font.family: Theme.monoFont
                                font.pointSize: Theme.iconPointSize
                                color: rowArea.containsMouse ? actionRow.modelData.accent : Theme.fgMuted
                            }

                            Text {
                                Layout.fillWidth: true
                                text: actionRow.modelData.label
                                font.family: Theme.fontFamily
                                font.pointSize: Theme.fontSizeSmall
                                color: Theme.fg
                            }
                        }

                        MouseArea {
                            id: rowArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (actionRow.modelData.confirm) {
                                    root.pendingAction = actionRow.modelData.id;
                                } else {
                                    root.executeAction(actionRow.modelData.id);
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
