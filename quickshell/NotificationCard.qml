pragma ComponentBehavior: Bound

import Quickshell.Services.Notifications
import Quickshell.Widgets
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts

Rectangle {
    id: root

    required property var entry
    property bool isToast: false

    readonly property Notification notif: entry ? entry.notification : null
    readonly property string resolvedIcon: Notifications.resolveIcon(notif)
    readonly property bool isCritical: notif !== null && notif.urgency === NotificationUrgency.Critical
    readonly property bool isLow: notif !== null && notif.urgency === NotificationUrgency.Low
    readonly property color urgencyColor: isCritical ? Theme.red : (isLow ? Theme.fgDim : Theme.blue)

    readonly property NotificationAction defaultAction: {
        if (!notif || !notif.actions) return null;
        for (let i = 0; i < notif.actions.length; i++) {
            if (notif.actions[i] && notif.actions[i].identifier === "default") {
                return notif.actions[i];
            }
        }
        return null;
    }

    readonly property var visibleActions: {
        if (!notif || !notif.actions) return [];
        const out = [];
        for (let i = 0; i < notif.actions.length; i++) {
            const a = notif.actions[i];
            if (a && a.identifier !== "default" && a.text && a.text.length > 0) {
                out.push(a);
            }
        }
        return out;
    }

    readonly property bool canActivate: defaultAction !== null
        || (notif !== null && Niri.findWindowForApp(notif.desktopEntry, notif.appName) !== null)

    implicitHeight: contentCol.implicitHeight + 24
    radius: Theme.radius
    color: {
        if (cardArea.containsMouse && (isToast || canActivate)) {
            return isToast ? Theme.bg : Theme.bgSelected;
        }
        return isToast ? Theme.bgDark : Theme.bgSurface;
    }
    border.width: 1
    border.color: isCritical ? Theme.red : Theme.border

    Behavior on color {
        ColorAnimation { duration: 100 }
    }

    property bool appeared: !isToast
    opacity: appeared ? 1.0 : 0.0

    transform: Translate {
        x: root.appeared ? 0 : 18
        Behavior on x {
            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
        }
    }

    Behavior on opacity {
        NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
    }

    Component.onCompleted: {
        if (isToast) appeared = true;
    }

    // Soft drop shadow on floating toast cards
    RectangularShadow {
        visible: root.isToast
        anchors.fill: parent
        z: -1
        offset.x: 0
        offset.y: 5
        radius: root.radius
        blur: 16
        spread: 0
        color: Qt.rgba(0, 0, 0, 0.45)
        opacity: root.opacity
    }

    // Subtle 1px light inner top rim on floating toast cards
    Rectangle {
        visible: root.isToast
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: 1
        anchors.leftMargin: root.radius
        anchors.rightMargin: root.radius
        height: 1
        color: Qt.rgba(1, 1, 1, 0.08)
    }

    // Auto-expire timer for toasts (pauses while hovered, disabled for critical urgency)
    Timer {
        id: expireTimer
        running: root.isToast && !root.isCritical && !cardArea.containsMouse && root.notif !== null
        repeat: false
        interval: {
            if (!root.notif) return 5000;
            const t = root.notif.expireTimeout;
            if (t > 0) return Math.max(1500, Math.min(30000, Math.round(t * 1000)));
            return 5000;
        }
        onTriggered: {
            if (root.entry) Notifications.dismissPopup(root.entry.id);
        }
    }

    // Left urgency stripe
    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.margins: 6
        width: 3
        radius: 2
        color: root.urgencyColor
    }

    MouseArea {
        id: cardArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: (root.isToast || root.canActivate) ? Qt.PointingHandCursor : Qt.ArrowCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (!root.entry) return;
            if (mouse.button === Qt.RightButton) {
                Notifications.dismissNotification(root.entry.id);
                return;
            }
            let activated = false;
            if (root.defaultAction) {
                root.defaultAction.invoke();
                activated = true;
            }
            if (root.notif && Niri.focusWindowByApp(root.notif.desktopEntry, root.notif.appName)) {
                activated = true;
            }

            if (activated) {
                if (!root.isToast) Theme.shellPopupsClose();
                if (root.notif && !root.notif.resident) {
                    Notifications.dismissNotification(root.entry.id);
                } else if (root.isToast) {
                    Notifications.dismissPopup(root.entry.id);
                }
            } else if (root.isToast) {
                Notifications.dismissPopup(root.entry.id);
            }
        }
    }

    ColumnLayout {
        id: contentCol
        anchors.fill: parent
        anchors.topMargin: 12
        anchors.bottomMargin: 12
        anchors.leftMargin: 17
        anchors.rightMargin: 12
        spacing: 7

        // Top row: icon, app name, timestamp, close button
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            IconImage {
                visible: root.resolvedIcon.length > 0
                source: root.resolvedIcon
                implicitSize: Theme.iconSize
                mipmap: true
            }

            Text {
                Layout.fillWidth: true
                text: (root.notif && root.notif.appName) ? root.notif.appName : "Notification"
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pointSize: Theme.fontSizeCaption
                font.weight: Font.Medium
                color: root.isCritical ? Theme.red : Theme.fgMuted
            }

            Text {
                text: root.entry ? Notifications.formatTime(root.entry.receivedAt) : ""
                font.family: Theme.monoFont
                font.pointSize: Theme.fontSizeCaption
                color: Theme.fgDim
            }

            Rectangle {
                implicitWidth: Math.round(20 * Theme.uiScale)
                implicitHeight: Math.round(20 * Theme.uiScale)
                radius: 4
                color: closeArea.containsMouse ? Theme.bgSelected : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: "×"
                    font.family: Theme.monoFont
                    font.pointSize: Theme.fontSizeSmall
                    font.weight: Font.Bold
                    color: closeArea.containsMouse ? Theme.fg : Theme.fgDim
                }

                MouseArea {
                    id: closeArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (!root.entry) return;
                        if (root.isToast) {
                            Notifications.dismissPopup(root.entry.id);
                        } else {
                            Notifications.dismissNotification(root.entry.id);
                        }
                    }
                }
            }
        }

        // Summary
        Text {
            visible: root.notif !== null && root.notif.summary.length > 0
            Layout.fillWidth: true
            text: root.notif ? root.notif.summary : ""
            wrapMode: Text.Wrap
            maximumLineCount: root.isToast ? 2 : 4
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSizeSmall
            font.weight: Font.DemiBold
            color: Theme.fg
        }

        // Body
        Text {
            visible: root.notif !== null && root.notif.body.length > 0
            Layout.fillWidth: true
            text: root.notif ? root.notif.body : ""
            wrapMode: Text.Wrap
            maximumLineCount: root.isToast ? 3 : 8
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSizeSmall
            color: Theme.fgMuted
        }

        // Action buttons (excluding the implicit "default" card-click action)
        RowLayout {
            visible: root.visibleActions.length > 0
            Layout.fillWidth: true
            Layout.topMargin: 2
            spacing: 6

            Repeater {
                model: root.visibleActions

                delegate: Rectangle {
                    id: actionBtn
                    required property NotificationAction modelData

                    Layout.fillWidth: true
                    implicitHeight: Theme.pillHeight
                    radius: Theme.pillRadius
                    color: actionArea.containsMouse ? Theme.blue : (root.isToast ? Theme.bgSurface : Theme.bgDark)

                    Behavior on color {
                        ColorAnimation { duration: 100 }
                    }

                    Text {
                        anchors.centerIn: parent
                        width: parent.width - 10
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: actionBtn.modelData.text
                        font.family: Theme.fontFamily
                        font.pointSize: Theme.fontSizeCaption
                        font.weight: Font.Medium
                        color: actionArea.containsMouse ? Theme.onAccent : Theme.fg
                    }

                    MouseArea {
                        id: actionArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            actionBtn.modelData.invoke();
                            if (root.entry && root.notif && !root.notif.resident) {
                                Notifications.dismissPopup(root.entry.id);
                            }
                        }
                    }
                }
            }
        }
    }
}
