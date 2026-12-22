pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

Item {
    id: root

    required property string screenName
    readonly property var screenWorkspaces: Niri.workspacesForOutput(screenName)

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: wheel => {
            if (wheel.angleDelta.y > 0) {
                Niri.focusWorkspaceRelative(root.screenName, -1);
            } else if (wheel.angleDelta.y < 0) {
                Niri.focusWorkspaceRelative(root.screenName, 1);
            }
        }
    }

    RowLayout {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Repeater {
            model: root.screenWorkspaces

            delegate: Rectangle {
                id: pill

                required property var modelData
                readonly property bool isFocused: !!modelData.is_focused
                readonly property bool isActive: !!modelData.is_active
                readonly property bool isUrgent: !!modelData.is_urgent
                readonly property bool hasWindows: modelData.active_window_id !== null && modelData.active_window_id !== undefined
                readonly property string labelText: modelData.name ? `${modelData.idx}: ${modelData.name}` : String(modelData.idx)

                implicitHeight: Theme.pillHeight - 2
                implicitWidth: Math.max(Math.round((isFocused ? 30 : 24) * Theme.uiScale), label.implicitWidth + Theme.pillPaddingH)
                radius: Theme.pillRadius

                color: {
                    if (isUrgent) return Theme.red;
                    if (isFocused) return Theme.blue;
                    if (isActive) return Theme.bgFocus;
                    if (mouseArea.containsMouse) return Theme.bgSelected;
                    if (hasWindows) return Theme.bgSurface;
                    return "transparent";
                }

                border.width: (!isFocused && isActive) ? 1 : 0
                border.color: Theme.blue

                Behavior on color {
                    ColorAnimation { duration: 120; easing.type: Easing.OutCubic }
                }

                Behavior on implicitWidth {
                    NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
                }

                Text {
                    id: label
                    anchors.centerIn: parent
                    text: pill.labelText
                    font.family: Theme.monoFont
                    font.pointSize: Theme.fontSizeSmall
                    font.weight: (pill.isFocused || pill.isActive) ? Font.DemiBold : Font.Normal
                    color: {
                        if (pill.isFocused || pill.isUrgent) return Theme.onAccent;
                        if (pill.isActive) return Theme.fg;
                        if (pill.hasWindows) return Theme.fgMuted;
                        return Theme.fgDim;
                    }

                    Behavior on color {
                        ColorAnimation { duration: 120 }
                    }
                }

                MouseArea {
                    id: mouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Niri.focusWorkspace(root.screenName, pill.modelData.idx)
                }
            }
        }
    }
}
