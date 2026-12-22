pragma ComponentBehavior: Bound

import Quickshell
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    property bool popupOpen: false
    signal toggleRequested()

    onPopupOpenChanged: {
        if (popupOpen) Theme.refreshWallpapers();
    }

    function fileBasename(path) {
        if (!path) return "";
        const idx = path.lastIndexOf("/");
        const base = idx >= 0 ? path.slice(idx + 1) : path;
        const dot = base.lastIndexOf(".");
        return dot > 0 ? base.slice(0, dot) : base;
    }

    function shortDir(dir) {
        if (!dir) return "";
        if (Theme.homeDir.length > 0 && dir.startsWith(Theme.homeDir)) {
            return "~" + dir.slice(Theme.homeDir.length);
        }
        return dir;
    }

    implicitHeight: Theme.pillHeight
    implicitWidth: pillRow.implicitWidth + Math.round(12 * Theme.uiScale)
    radius: Theme.pillRadius
    color: (popupOpen || pillArea.containsMouse) ? Theme.bgSelected : Theme.bgSurface
    border.width: popupOpen ? 1 : 0
    border.color: Theme.blue

    Behavior on color {
        ColorAnimation { duration: 150 }
    }

    RowLayout {
        id: pillRow
        anchors.centerIn: parent
        spacing: 4

        // Overlapping theme swatch indicator (vibrant accents when dynamic, neutral Adwaita dot when off)
        Item {
            implicitWidth: Math.round(16 * Theme.uiScale)
            implicitHeight: Math.round(12 * Theme.uiScale)
            Layout.alignment: Qt.AlignVCenter

            Rectangle {
                width: Math.round(9 * Theme.uiScale)
                height: width
                radius: width / 2
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.matchWallpaper ? Theme.blue : Theme.fgDim
                border.width: 1
                border.color: Theme.bgSurface

                Behavior on color {
                    ColorAnimation { duration: 180 }
                }
            }

            Rectangle {
                width: Math.round(9 * Theme.uiScale)
                height: width
                radius: width / 2
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.matchWallpaper ? Theme.cyan : Theme.blue
                border.width: 1
                border.color: Theme.bgSurface

                Behavior on color {
                    ColorAnimation { duration: 180 }
                }
            }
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
                Theme.toggleMatchWallpaper();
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
        implicitHeight: Math.min(Math.round(500 * Theme.uiScale), popupBody.implicitHeight + 24)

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

            Behavior on color {
                ColorAnimation { duration: 180 }
            }

            ColumnLayout {
                id: popupBody
                anchors.fill: parent
                anchors.margins: 12
                spacing: 10

                // Header + Match Wallpaper toggle switch
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: "Match Wallpaper"
                            font.family: Theme.fontFamily
                            font.pointSize: Theme.fontSize
                            font.weight: Font.DemiBold
                            color: Theme.fg
                        }

                        Text {
                            text: Theme.themeLabel
                            font.family: Theme.fontFamily
                            font.pointSize: Theme.fontSizeCaption
                            color: Theme.fgMuted
                        }
                    }

                    // Toggle switch
                    Rectangle {
                        implicitWidth: 38
                        implicitHeight: 22
                        radius: 11
                        color: Theme.matchWallpaper ? Theme.blue : Theme.bgSurface

                        Behavior on color {
                            ColorAnimation { duration: 140 }
                        }

                        Rectangle {
                            width: 16
                            height: 16
                            radius: 8
                            anchors.verticalCenter: parent.verticalCenter
                            x: Theme.matchWallpaper ? parent.width - width - 3 : 3
                            color: Theme.matchWallpaper ? Theme.onAccent : Theme.fgDim

                            Behavior on x {
                                NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Theme.toggleMatchWallpaper()
                        }
                    }
                }

                // Live palette swatch preview
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: Theme.paletteSwatches

                        delegate: Rectangle {
                            required property color modelData
                            Layout.fillWidth: true
                            implicitHeight: 10
                            radius: 5
                            color: modelData
                            border.width: 1
                            border.color: Theme.border

                            Behavior on color {
                                ColorAnimation { duration: 180 }
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: Theme.border
                }

                // Wallpaper picker header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1

                        Text {
                            text: "Wallpapers"
                            font.family: Theme.fontFamily
                            font.pointSize: Theme.fontSizeSmall
                            font.weight: Font.DemiBold
                            color: Theme.fg
                        }

                        Text {
                            visible: Theme.wallpaperSourceDir.length > 0
                            text: root.shortDir(Theme.wallpaperSourceDir)
                            elide: Text.ElideMiddle
                            Layout.fillWidth: true
                            font.family: Theme.monoFont
                            font.pointSize: Theme.fontSizeCaption
                            color: Theme.fgDim
                        }
                    }

                    // Next wallpaper button
                    Rectangle {
                        visible: Theme.wallpaperList.length > 1
                        implicitHeight: Theme.pillHeight - 2
                        implicitWidth: nextLabel.implicitWidth + Theme.pillPaddingH
                        radius: Theme.pillRadius
                        color: nextArea.containsMouse ? Theme.bgSelected : Theme.bgSurface

                        Text {
                            id: nextLabel
                            anchors.centerIn: parent
                            text: "Next"
                            font.family: Theme.fontFamily
                            font.pointSize: Theme.fontSizeCaption
                            color: Theme.fgMuted
                        }

                        MouseArea {
                            id: nextArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Theme.nextWallpaper()
                        }
                    }

                    // Refresh folder scan button
                    Rectangle {
                        implicitHeight: Theme.pillHeight - 2
                        implicitWidth: refreshLabel.implicitWidth + Theme.pillPaddingH
                        radius: Theme.pillRadius
                        color: refreshArea.containsMouse ? Theme.bgSelected : Theme.bgSurface

                        Text {
                            id: refreshLabel
                            anchors.centerIn: parent
                            text: "Refresh"
                            font.family: Theme.fontFamily
                            font.pointSize: Theme.fontSizeCaption
                            color: Theme.fgMuted
                        }

                        MouseArea {
                            id: refreshArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Theme.refreshWallpapers()
                        }
                    }
                }

                // Empty state
                Text {
                    visible: Theme.wallpaperList.length === 0
                    Layout.fillWidth: true
                    Layout.topMargin: 12
                    Layout.bottomMargin: 12
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: "No wallpapers found in ~/Pictures/Wallpapers or ~/Pictures"
                    font.family: Theme.fontFamily
                    font.pointSize: Theme.fontSizeSmall
                    color: Theme.fgDim
                }

                // Scrollable 2-column thumbnail grid
                Flickable {
                    visible: Theme.wallpaperList.length > 0
                    Layout.fillWidth: true
                    implicitHeight: Math.min(310, thumbGrid.implicitHeight)
                    contentHeight: thumbGrid.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    GridLayout {
                        id: thumbGrid
                        width: parent.width
                        columns: 2
                        columnSpacing: 8
                        rowSpacing: 8

                        Repeater {
                            model: Theme.wallpaperList

                            delegate: Rectangle {
                                id: thumbCard
                                required property string modelData
                                readonly property bool isActive: Theme.wallpaperPath === modelData

                                Layout.fillWidth: true
                                implicitHeight: 88
                                radius: Theme.pillRadius
                                color: Theme.bgSurface
                                clip: true

                                Image {
                                    anchors.fill: parent
                                    source: "file://" + encodeURI(thumbCard.modelData)
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    smooth: true
                                    sourceSize.width: 300
                                    sourceSize.height: 180
                                }

                                // Bottom filename scrim
                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.bottom: parent.bottom
                                    height: 22
                                    color: Qt.rgba(0, 0, 0, 0.58)

                                    Text {
                                        anchors.fill: parent
                                        anchors.leftMargin: 6
                                        anchors.rightMargin: 6
                                        verticalAlignment: Text.AlignVCenter
                                        elide: Text.ElideRight
                                        text: root.fileBasename(thumbCard.modelData)
                                        font.family: Theme.fontFamily
                                        font.pointSize: Theme.fontSizeCaption
                                        font.weight: thumbCard.isActive ? Font.DemiBold : Font.Normal
                                        color: "#ffffff"
                                    }
                                }

                                // Selection / hover border overlay
                                Rectangle {
                                    anchors.fill: parent
                                    radius: Theme.pillRadius
                                    color: "transparent"
                                    border.width: thumbCard.isActive ? 2 : (thumbArea.containsMouse ? 1 : 0)
                                    border.color: thumbCard.isActive ? Theme.blue : Theme.fgMuted
                                }

                                MouseArea {
                                    id: thumbArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Theme.setWallpaper(thumbCard.modelData)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
