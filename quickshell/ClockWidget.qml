import Quickshell
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    property bool showFullDateTime: false

    implicitHeight: Theme.pillHeight
    implicitWidth: row.implicitWidth + Theme.pillPaddingH
    radius: Theme.pillRadius
    color: mouseArea.containsMouse ? Theme.bgSelected : Theme.bgSurface

    Behavior on color {
        ColorAnimation { duration: 120 }
    }

    Behavior on implicitWidth {
        NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
    }

    SystemClock {
        id: clock
        precision: root.showFullDateTime ? SystemClock.Seconds : SystemClock.Minutes
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 8

        Text {
            visible: root.showFullDateTime
            text: Qt.formatDateTime(clock.date, "ddd, MMM d, yyyy")
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSizeSmall
            color: Theme.fgMuted
        }

        Text {
            text: Qt.formatDateTime(clock.date, root.showFullDateTime ? "HH:mm:ss" : "HH:mm")
            font.family: Theme.monoFont
            font.pointSize: Theme.fontSizeSmall
            font.weight: Font.DemiBold
            color: Theme.fg
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.showFullDateTime = !root.showFullDateTime
    }
}
