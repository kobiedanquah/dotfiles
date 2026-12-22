import Quickshell
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    property bool showSeconds: false

    implicitHeight: 24
    implicitWidth: row.implicitWidth + 14
    radius: Theme.pillRadius
    color: mouseArea.containsMouse ? Theme.bgSelected : Theme.bgSurface

    Behavior on color {
        ColorAnimation { duration: 120 }
    }

    SystemClock {
        id: clock
        precision: root.showSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 6

        Text {
            text: Qt.formatDateTime(clock.date, "ddd MMM d")
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.fgMuted
        }

        Text {
            text: Qt.formatDateTime(clock.date, root.showSeconds ? "HH:mm:ss" : "HH:mm")
            font.family: Theme.monoFont
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.DemiBold
            color: Theme.fg
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.showSeconds = !root.showSeconds
    }
}
