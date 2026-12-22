import Quickshell
import QtQuick

PopupWindow {
    id: tooltip

    required property Item targetItem
    property string text: ""
    property bool active: false

    property bool showNow: false

    visible: showNow && text.length > 0
    grabFocus: false
    color: "transparent"
    implicitWidth: pill.implicitWidth
    implicitHeight: pill.implicitHeight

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
        margins.top: 8
    }

    Rectangle {
        id: pill
        implicitWidth: label.implicitWidth + 16
        implicitHeight: label.implicitHeight + 10
        radius: Theme.pillRadius
        color: Theme.bgDark
        border.width: 1
        border.color: Theme.border
        opacity: tooltip.visible ? 1.0 : 0.0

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
