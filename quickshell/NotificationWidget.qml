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

    implicitHeight: Theme.pillHeight
    implicitWidth: pillRow.implicitWidth + Theme.pillPaddingH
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
            implicitWidth: Math.round(13 * Theme.uiScale)
            implicitHeight: Math.round(14 * Theme.uiScale)
            Layout.alignment: Qt.AlignVCenter

            property color strokeColor: Notifications.dnd
                ? Theme.fgDim
                : (Notifications.unreadCount > 0 ? Theme.blue : Theme.fgMuted)
            property bool isDnd: Notifications.dnd

            onStrokeColorChanged: requestPaint()
            onIsDndChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()

            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const sx = width / 13.0;
                const sy = height / 14.0;
                ctx.strokeStyle = strokeColor;
                ctx.fillStyle = strokeColor;
                ctx.lineWidth = Math.max(1.2, 1.3 * Theme.uiScale);
                ctx.lineCap = "round";
                ctx.lineJoin = "round";

                // Bell dome
                ctx.beginPath();
                ctx.moveTo(2.2 * sx, 10.2 * sy);
                ctx.lineTo(10.8 * sx, 10.2 * sy);
                ctx.lineTo(9.8 * sx, 8.6 * sy);
                ctx.lineTo(9.8 * sx, 5.4 * sy);
                ctx.arc(6.5 * sx, 5.4 * sy, 3.3 * sx, 0, Math.PI, true);
                ctx.lineTo(3.2 * sx, 8.6 * sy);
                ctx.closePath();
                ctx.stroke();

                // Clapper
                ctx.beginPath();
                ctx.arc(6.5 * sx, 11.8 * sy, 1.0 * sx, 0, Math.PI * 2);
                ctx.fill();

                // DND slash
                if (isDnd) {
                    ctx.strokeStyle = Theme.red;
                    ctx.lineWidth = Math.max(1.3, 1.5 * Theme.uiScale);
                    ctx.beginPath();
                    ctx.moveTo(1.8 * sx, 2.0 * sy);
                    ctx.lineTo(11.2 * sx, 12.2 * sy);
                    ctx.stroke();
                }
            }
        }

        Text {
            visible: Notifications.dnd || Notifications.unreadCount > 0
            text: Notifications.dnd ? "DND" : String(Notifications.unreadCount)
            font.family: Theme.monoFont
            font.pointSize: Theme.fontSizeSmall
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
        implicitWidth: Theme.popupWidthWide
        implicitHeight: Math.min(Math.round(480 * Theme.uiScale), popupBody.implicitHeight + 24)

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
