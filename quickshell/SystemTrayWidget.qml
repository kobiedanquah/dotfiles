pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    visible: trayRepeater.count > 0
    implicitHeight: 24
    implicitWidth: row.implicitWidth + 10
    radius: Theme.pillRadius
    color: Theme.bgSurface

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 4

        Repeater {
            id: trayRepeater
            model: SystemTray.items

            delegate: Rectangle {
                id: trayItem
                required property SystemTrayItem modelData

                implicitWidth: 22
                implicitHeight: 20
                radius: 4
                color: mouseArea.containsMouse ? Theme.bgSelected : "transparent"

                Behavior on color {
                    ColorAnimation { duration: 100 }
                }

                IconImage {
                    anchors.centerIn: parent
                    source: trayItem.modelData.icon
                    implicitSize: 15
                    mipmap: true
                }

                QsMenuAnchor {
                    id: menuAnchor
                    menu: trayItem.modelData.menu
                    anchor {
                        item: trayItem
                        edges: Edges.Bottom
                        gravity: Edges.Bottom
                        margins.top: 6
                    }
                }

                MouseArea {
                    id: mouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

                    onClicked: mouse => {
                        if (mouse.button === Qt.LeftButton) {
                            if (trayItem.modelData.onlyMenu && trayItem.modelData.hasMenu) {
                                menuAnchor.open();
                            } else {
                                trayItem.modelData.activate();
                            }
                        } else if (mouse.button === Qt.RightButton) {
                            if (trayItem.modelData.hasMenu) {
                                menuAnchor.open();
                            }
                        } else if (mouse.button === Qt.MiddleButton) {
                            trayItem.modelData.secondaryActivate();
                        }
                    }

                    onWheel: wheel => {
                        trayItem.modelData.scroll(wheel.angleDelta.y, false);
                    }
                }
            }
        }
    }
}
