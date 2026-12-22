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

    property int viewYear: clock.date.getFullYear()
    property int viewMonth: clock.date.getMonth() // 0-11

    onPopupOpenChanged: {
        if (popupOpen) {
            viewYear = clock.date.getFullYear();
            viewMonth = clock.date.getMonth();
        }
    }

    readonly property bool isCurrentMonth: viewYear === clock.date.getFullYear() && viewMonth === clock.date.getMonth()

    function shiftMonth(delta) {
        const d = new Date(viewYear, viewMonth + delta, 1);
        viewYear = d.getFullYear();
        viewMonth = d.getMonth();
    }

    function jumpToToday() {
        viewYear = clock.date.getFullYear();
        viewMonth = clock.date.getMonth();
    }

    // Build 42-cell Monday-first calendar grid
    readonly property var calendarCells: {
        const today = clock.date;
        const tY = today.getFullYear();
        const tM = today.getMonth();
        const tD = today.getDate();

        const firstOfMonth = new Date(viewYear, viewMonth, 1);
        const startOffset = (firstOfMonth.getDay() + 6) % 7; // Monday = 0
        const startDate = new Date(viewYear, viewMonth, 1 - startOffset);

        const cells = [];
        for (let i = 0; i < 42; i++) {
            const d = new Date(startDate.getFullYear(), startDate.getMonth(), startDate.getDate() + i);
            cells.push({
                day: d.getDate(),
                inMonth: d.getMonth() === viewMonth,
                isToday: d.getFullYear() === tY && d.getMonth() === tM && d.getDate() === tD
            });
        }
        return cells;
    }

    implicitHeight: Theme.pillHeight
    implicitWidth: row.implicitWidth + Theme.pillPaddingH
    radius: Theme.pillRadius
    color: (popupOpen || mouseArea.containsMouse) ? Theme.bgSelected : "transparent"
    border.width: popupOpen ? 1 : 0
    border.color: Theme.blue

    Behavior on color {
        ColorAnimation { duration: 120 }
    }

    SystemClock {
        id: clock
        precision: root.popupOpen ? SystemClock.Seconds : SystemClock.Minutes
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 6

        Text {
            text: Qt.formatDateTime(clock.date, "HH:mm")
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
        onClicked: root.toggleRequested()
    }

    BarTooltip {
        targetItem: root
        text: Qt.formatDateTime(clock.date, "dddd, MMM d, yyyy")
        active: mouseArea.containsMouse && !root.popupOpen
    }

    PopupWindow {
        id: popup
        visible: root.popupOpen
        grabFocus: true
        color: "transparent"
        implicitWidth: Math.round(296 * Theme.uiScale) + 24
        implicitHeight: popupBody.implicitHeight + 32 + Theme.popupTopOffset + 22

        onVisibleChanged: {
            if (visible) {
                popupFrame.forceActiveFocus();
            } else if (root.popupOpen) {
                root.closeRequested();
            }
        }

        anchor {
            item: root
            edges: Edges.Bottom
            gravity: Edges.Bottom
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
            anchors.topMargin: Theme.popupTopOffset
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

                // Live time & full date header
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        text: Qt.formatDateTime(clock.date, "HH:mm:ss")
                        font.family: Theme.monoFont
                        font.pointSize: Theme.fontSizeLarge
                        font.weight: Font.Bold
                        color: Theme.blue
                    }

                    Text {
                        text: Qt.formatDateTime(clock.date, "dddd, MMMM d, yyyy")
                        font.family: Theme.fontFamily
                        font.pointSize: Theme.fontSizeSmall
                        color: Theme.fgMuted
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: Theme.border
                }

                // Month navigation bar
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    Rectangle {
                        implicitWidth: Theme.pillHeight
                        implicitHeight: Theme.pillHeight
                        radius: Theme.pillRadius
                        color: prevMonthArea.containsMouse ? Theme.bgSelected : Theme.bgSurface

                        Text {
                            anchors.centerIn: parent
                            text: "‹"
                            font.family: Theme.monoFont
                            font.pointSize: Theme.fontSize
                            font.weight: Font.Bold
                            color: Theme.fg
                        }

                        MouseArea {
                            id: prevMonthArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.shiftMonth(-1)
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: Qt.formatDate(new Date(root.viewYear, root.viewMonth, 1), "MMMM yyyy")
                        font.family: Theme.fontFamily
                        font.pointSize: Theme.fontSizeSmall
                        font.weight: Font.DemiBold
                        color: Theme.fg
                    }

                    Rectangle {
                        visible: !root.isCurrentMonth
                        implicitHeight: Theme.pillHeight
                        implicitWidth: todayLabel.implicitWidth + 10
                        radius: Theme.pillRadius
                        color: todayArea.containsMouse ? Theme.blue : Theme.bgSurface

                        Text {
                            id: todayLabel
                            anchors.centerIn: parent
                            text: "Today"
                            font.family: Theme.fontFamily
                            font.pointSize: Theme.fontSizeCaption
                            color: todayArea.containsMouse ? Theme.onAccent : Theme.fgMuted
                        }

                        MouseArea {
                            id: todayArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.jumpToToday()
                        }
                    }

                    Rectangle {
                        implicitWidth: Theme.pillHeight
                        implicitHeight: Theme.pillHeight
                        radius: Theme.pillRadius
                        color: nextMonthArea.containsMouse ? Theme.bgSelected : Theme.bgSurface

                        Text {
                            anchors.centerIn: parent
                            text: "›"
                            font.family: Theme.monoFont
                            font.pointSize: Theme.fontSize
                            font.weight: Font.Bold
                            color: Theme.fg
                        }

                        MouseArea {
                            id: nextMonthArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.shiftMonth(1)
                        }
                    }
                }

                // Weekday headers (Mon..Sun)
                GridLayout {
                    Layout.fillWidth: true
                    columns: 7
                    columnSpacing: 4
                    rowSpacing: 6

                    Repeater {
                        model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

                        delegate: Text {
                            required property string modelData
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: modelData
                            font.family: Theme.monoFont
                            font.pointSize: Theme.fontSizeCaption
                            font.weight: Font.Medium
                            color: Theme.fgDim
                        }
                    }

                    // 42 day cells
                    Repeater {
                        model: root.calendarCells

                        delegate: Rectangle {
                            id: dayCell
                            required property var modelData

                            Layout.fillWidth: true
                            implicitHeight: Math.round(26 * Theme.uiScale)
                            radius: Theme.pillRadius
                            color: modelData.isToday ? Theme.blue : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: String(dayCell.modelData.day)
                                font.family: Theme.monoFont
                                font.pointSize: Theme.fontSizeCaption
                                font.weight: dayCell.modelData.isToday ? Font.Bold : Font.Normal
                                color: {
                                    if (dayCell.modelData.isToday) return Theme.onAccent;
                                    if (dayCell.modelData.inMonth) return Theme.fg;
                                    return Theme.fgDim;
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
