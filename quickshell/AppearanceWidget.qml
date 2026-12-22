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
        ColorAnimation { duration: 120 }
    }

    RowLayout {
        id: pillRow
        anchors.centerIn: parent
        spacing: 4

        // Crisp drawn framed-landscape wallpaper icon
        Canvas {
            id: wallIcon
            implicitWidth: Math.round(15 * Theme.uiScale)
            implicitHeight: Math.round(12 * Theme.uiScale)
            Layout.alignment: Qt.AlignVCenter

            property color strokeColor: root.popupOpen ? Theme.blue : Theme.fgMuted

            onStrokeColorChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()

            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const sx = width / 15.0;
                const sy = height / 12.0;
                ctx.strokeStyle = strokeColor;
                ctx.fillStyle = strokeColor;
                ctx.lineWidth = Math.max(1.1, 1.2 * Theme.uiScale);
                ctx.lineCap = "round";
                ctx.lineJoin = "round";

                // Outer frame
                ctx.beginPath();
                ctx.roundedRect(1 * sx, 1 * sy, 13 * sx, 10 * sy, 2 * sx, 2 * sy);
                ctx.stroke();

                // Mountain ridge
                ctx.beginPath();
                ctx.moveTo(2.2 * sx, 9.6 * sy);
                ctx.lineTo(5.8 * sx, 5.4 * sy);
                ctx.lineTo(8.4 * sx, 8.2 * sy);
                ctx.lineTo(10.6 * sx, 6.2 * sy);
                ctx.lineTo(12.8 * sx, 9.6 * sy);
                ctx.stroke();

                // Sun dot
                ctx.beginPath();
                ctx.arc(10.8 * sx, 3.6 * sy, 1.0 * sx, 0, Math.PI * 2);
                ctx.fill();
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
                Theme.nextWallpaper();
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
        implicitHeight: Math.min(Math.round(460 * Theme.uiScale), popupBody.implicitHeight + 24)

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
                            font.pointSize: Theme.fontSize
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

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: Theme.border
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
                    implicitHeight: Math.min(Math.round(350 * Theme.uiScale), thumbGrid.implicitHeight)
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
                                implicitHeight: Math.round(88 * Theme.uiScale)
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
                                    height: Math.round(22 * Theme.uiScale)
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
