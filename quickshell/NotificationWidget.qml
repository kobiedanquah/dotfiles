pragma ComponentBehavior: Bound

import Quickshell
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    property bool popupOpen: false
    signal toggleRequested()

    onPopupOpenChanged: {
        if (popupOpen) Notifications.markAllRead();
    }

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

        // Crisp drawn bell icon (with slash when DND is active)
        Canvas {
            id: bellIcon
            implicitWidth: 13
            implicitHeight: 14
            Layout.alignment: Qt.AlignVCenter

            property color strokeColor: Notifications.dnd
                ? Theme.fgDim
                : (Notifications.unreadCount > 0 ? Theme.blue : Theme.fgMuted)
            property bool isDnd: Notifications.dnd

            onStrokeColorChanged: requestPaint()
            onIsDndChanged: requestPaint()

            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                ctx.strokeStyle = strokeColor;
                ctx.fillStyle = strokeColor;
                ctx.lineWidth = 1.3;
                ctx.lineCap = "round";
                ctx.lineJoin = "round";

                // Bell dome
                ctx.beginPath();
                ctx.moveTo(2.2, 10.2);
                ctx.lineTo(10.8, 10.2);
                ctx.lineTo(9.8, 8.6);
                ctx.lineTo(9.8, 5.4);
                ctx.arc(6.5, 5.4, 3.3, 0, Math.PI, true);
                ctx.lineTo(3.2, 8.6);
                ctx.closePath();
                ctx.stroke();

                // Clapper
                ctx.beginPath();
                ctx.arc(6.5, 11.8, 1.0, 0, Math.PI * 2);
                ctx.fill();

                // DND slash
                if (isDnd) {
                    ctx.strokeStyle = Theme.red;
                    ctx.lineWidth = 1.5;
                    ctx.beginPath();
                    ctx.moveTo(1.8, 2.0);
                    ctx.lineTo(11.2, 12.2);
                    ctx.stroke();
                }
            }
        }

        Text {
            visible: Notifications.dnd || Notifications.unreadCount > 0
            text: Notifications.dnd ? "DND" : String(Notifications.unreadCount)
            font.family: Theme.monoFont
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Notifications.unreadCount > 0 ? Font.DemiBold : Font.Normal
            color: Notifications.dnd ? Theme.fgDim : Theme.blue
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
                Notifications.dnd = !Notifications.dnd;
            } else {
                root.toggleRequested();
            }
        }
    }

    PopupWindow {
        id: popup
        visible: root.popupOpen
        color: "transparent"
        implicitWidth: 340
        implicitHeight: Math.min(480, popupBody.implicitHeight + 24)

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
                    spacing: 6

                    Text {
                        text: Notifications.history.length > 0
                            ? `Notifications (${Notifications.history.length})`
                            : "Notifications"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize
                        font.weight: Font.DemiBold
                        color: Theme.fg
                    }

                    Item { Layout.fillWidth: true }

                    // DND toggle
                    Rectangle {
                        implicitHeight: 24
                        implicitWidth: dndLabel.implicitWidth + 14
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
                            font.pixelSize: 11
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
                        implicitHeight: 24
                        implicitWidth: clearLabel.implicitWidth + 14
                        radius: Theme.pillRadius
                        color: clearArea.containsMouse ? Theme.red : Theme.bgSurface

                        Text {
                            id: clearLabel
                            anchors.centerIn: parent
                            text: "Clear"
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            color: clearArea.containsMouse ? Theme.bgDark : Theme.fgMuted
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
                    font.pixelSize: Theme.fontSizeSmall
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
                        spacing: 8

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
