pragma ComponentBehavior: Bound

import Quickshell
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts

Rectangle {
    id: root

    property bool popupOpen: false
    signal toggleRequested()
    signal closeRequested()

    onPopupOpenChanged: {
        if (popupOpen) Notifications.markAllRead();
    }

    implicitHeight: Theme.pillHeight
    implicitWidth: pillRow.implicitWidth + Theme.pillPaddingH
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
        spacing: 5

        // Nerd Font Material Design Bell glyphs
        Text {
            text: Notifications.dnd
                ? String.fromCodePoint(0xF009B) // nf-md-bell_off
                : (Notifications.unreadCount > 0
                    ? String.fromCodePoint(0xF009A) // nf-md-bell
                    : String.fromCodePoint(0xF009C)) // nf-md-bell_outline
            font.family: Theme.monoFont
            font.pointSize: Theme.iconPointSize
            color: Notifications.dnd
                ? Theme.fgDim
                : (Notifications.unreadCount > 0 ? Theme.blue : Theme.fgMuted)

            Behavior on color {
                ColorAnimation { duration: 120 }
            }
        }

        Text {
            visible: !Notifications.dnd && Notifications.unreadCount > 0
            text: String(Notifications.unreadCount)
            font.family: Theme.monoFont
            font.pointSize: Theme.fontSizeSmall
            font.weight: Font.DemiBold
            color: Theme.blue
        }
    }

    function tooltipText() {
        if (Notifications.dnd) return "Do Not Disturb";
        if (Notifications.unreadCount > 0) {
            return `${Notifications.unreadCount} unread notification${Notifications.unreadCount === 1 ? "" : "s"}`;
        }
        if (Notifications.history.length > 0) {
            return `${Notifications.history.length} notification${Notifications.history.length === 1 ? "" : "s"}`;
        }
        return "No notifications";
    }

    MouseArea {
        id: pillArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton

        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                Notifications.dnd = !Notifications.dnd;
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
        implicitWidth: Theme.popupWidthWide + 24
        implicitHeight: Math.min(Math.round(500 * Theme.uiScale), popupBody.implicitHeight + 32) + 28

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

            Keys.onEscapePressed: root.closeRequested()

            ColumnLayout {
                id: popupBody
                anchors.fill: parent
                anchors.margins: 16
                spacing: 14

                // Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        text: Notifications.history.length > 0
                            ? `Notifications (${Notifications.history.length})`
                            : "Notifications"
                        font.family: Theme.fontFamily
                        font.pointSize: Theme.fontSize
                        font.weight: Font.DemiBold
                        color: Theme.fg
                    }

                    Item { Layout.fillWidth: true }

                    // DND toggle
                    Rectangle {
                        implicitHeight: Theme.pillHeight
                        implicitWidth: dndLabel.implicitWidth + Theme.pillPaddingH
                        radius: Theme.pillRadius
                        color: Notifications.dnd
                            ? Theme.bgFocus
                            : (dndArea.containsMouse ? Theme.bgSelected : Theme.bgSurface)
                        border.width: Notifications.dnd ? 1 : 0
                        border.color: Theme.magenta

                        Text {
                            id: dndLabel
                            anchors.centerIn: parent
                            text: "DND"
                            font.family: Theme.fontFamily
                            font.pointSize: Theme.fontSizeCaption
                            font.weight: Notifications.dnd ? Font.DemiBold : Font.Normal
                            color: Notifications.dnd ? Theme.magenta : Theme.fgMuted
                        }

                        MouseArea {
                            id: dndArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Notifications.dnd = !Notifications.dnd
                        }
                    }

                    // Clear all button
                    Rectangle {
                        visible: Notifications.history.length > 0
                        implicitHeight: Theme.pillHeight
                        implicitWidth: clearLabel.implicitWidth + Theme.pillPaddingH
                        radius: Theme.pillRadius
                        color: clearArea.containsMouse ? Theme.red : Theme.bgSurface

                        Text {
                            id: clearLabel
                            anchors.centerIn: parent
                            text: "Clear"
                            font.family: Theme.fontFamily
                            font.pointSize: Theme.fontSizeCaption
                            font.weight: Font.Medium
                            color: clearArea.containsMouse ? Theme.onAccent : Theme.fgMuted
                        }

                        MouseArea {
                            id: clearArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Notifications.clearAll()
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: Theme.border
                }

                // Empty state
                Text {
                    visible: Notifications.history.length === 0
                    Layout.fillWidth: true
                    Layout.topMargin: 14
                    Layout.bottomMargin: 14
                    horizontalAlignment: Text.AlignHCenter
                    text: Notifications.dnd ? "Do Not Disturb is active" : "No notifications"
                    font.family: Theme.fontFamily
                    font.pointSize: Theme.fontSizeSmall
                    color: Theme.fgDim
                }

                // Scrollable history list
                Flickable {
                    visible: Notifications.history.length > 0
                    Layout.fillWidth: true
                    implicitHeight: Math.min(390, historyCol.implicitHeight)
                    contentHeight: historyCol.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    ColumnLayout {
                        id: historyCol
                        width: parent.width
                        spacing: 10

                        Repeater {
                            model: Notifications.history

                            delegate: NotificationCard {
                                required property var modelData
                                Layout.fillWidth: true
                                entry: modelData
                                isToast: false
                            }
                        }
                    }
                }
            }
        }
    }
}
