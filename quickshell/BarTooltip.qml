import Quickshell
import QtQuick
import QtQuick.Effects

PopupWindow {
    id: tooltip

    required property Item targetItem
    property string text: ""
    property bool active: false

    property bool showNow: false

    visible: showNow && text.length > 0
    grabFocus: false
    color: "transparent"
    implicitWidth: pill.implicitWidth + 16
    implicitHeight: pill.implicitHeight + Theme.popupTopOffset + 12

    onActiveChanged: {
        if (active) {
            delayTimer.restart();
        } else {
            delayTimer.stop();
            showNow = false;
        }
    }

    Timer {
        id: delayTimer
        interval: 350
        repeat: false
        onTriggered: {
            if (tooltip.active) tooltip.showNow = true;
        }
    }

    anchor {
        item: tooltip.targetItem
        edges: Edges.Bottom
        gravity: Edges.Bottom
    }

    RectangularShadow {
        anchors.fill: pill
        offset.x: 0
        offset.y: 4
        radius: pill.radius
        blur: 14
        spread: 0
        color: Qt.rgba(0, 0, 0, 0.42)
        opacity: pill.opacity
    }

    Rectangle {
        id: pill
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: Theme.popupTopOffset - 2
        implicitWidth: label.implicitWidth + 16
        implicitHeight: label.implicitHeight + 10
        radius: Theme.pillRadius
        color: Theme.bgDark
        border.width: 1
        border.color: Theme.border
        opacity: tooltip.visible ? 1.0 : 0.0

        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: 1
            anchors.leftMargin: Theme.pillRadius
            anchors.rightMargin: Theme.pillRadius
            height: 1
            color: Qt.rgba(1, 1, 1, 0.08)
        }

        Behavior on opacity {
            NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
        }

        Text {
            id: label
            anchors.centerIn: parent
            text: tooltip.text
            textFormat: Text.PlainText
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSizeCaption
            color: Theme.fg
        }
    }
}
