pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts

Rectangle {
    id: root

    property bool popupOpen: false
    signal openRequested()
    signal closeRequested()

    property SystemTrayItem activeTrayItem: null
    property Item activeAnchorItem: null
    property var menuStack: []

    readonly property var currentMenuHandle: menuStack.length > 0 ? menuStack[menuStack.length - 1] : null
    readonly property bool inSubmenu: menuStack.length > 1

    onPopupOpenChanged: {
        if (!popupOpen) {
            menuStack = [];
            activeTrayItem = null;
            activeAnchorItem = null;
        }
    }

    function openMenuFor(trayItem, anchorItem) {
        if (!trayItem || !trayItem.hasMenu || !trayItem.menu) return;

        // Clicking the same item while its menu is open toggles it closed
        if (popupOpen && activeTrayItem === trayItem) {
            closeRequested();
            return;
        }

        activeTrayItem = trayItem;
        activeAnchorItem = anchorItem;
        menuStack = [trayItem.menu];
        openRequested();
    }

    function pushSubmenu(entry) {
        if (!entry || !entry.hasChildren) return;
        menuStack = menuStack.concat([entry]);
    }

    function popSubmenu() {
        if (menuStack.length <= 1) return;
        menuStack = menuStack.slice(0, menuStack.length - 1);
    }

    function headerTitle() {
        if (inSubmenu && currentMenuHandle && currentMenuHandle.text) {
            return currentMenuHandle.text;
        }
        if (!activeTrayItem) return "Menu";
        return activeTrayItem.tooltipTitle || activeTrayItem.title || activeTrayItem.id || "Menu";
    }

    visible: trayRepeater.count > 0
    implicitHeight: Theme.pillHeight
    implicitWidth: row.implicitWidth + Math.round(6 * Theme.uiScale)
    radius: Theme.pillRadius
    color: "transparent"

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
                readonly property bool isMenuOpen: root.popupOpen && root.activeTrayItem === modelData

                implicitWidth: Theme.pillHeight - 2
                implicitHeight: Theme.pillHeight - 4
                radius: 4
                color: isMenuOpen ? Theme.bgFocus : (mouseArea.containsMouse ? Theme.bgSelected : "transparent")
                border.width: isMenuOpen ? 1 : 0
                border.color: Theme.blue

                Behavior on color {
                    ColorAnimation { duration: 100 }
                }

                IconImage {
                    anchors.centerIn: parent
                    source: trayItem.modelData.icon
                    implicitSize: Theme.iconSize
                    mipmap: true
                }

                MouseArea {
                    id: mouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton) {
                            if (trayItem.modelData.hasMenu) {
                                root.openMenuFor(trayItem.modelData, trayItem);
                            }
                        } else if (mouse.button === Qt.LeftButton) {
                            if (trayItem.modelData.onlyMenu && trayItem.modelData.hasMenu) {
                                root.openMenuFor(trayItem.modelData, trayItem);
                            } else {
                                if (root.popupOpen) root.closeRequested();
                                trayItem.modelData.activate();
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

    QsMenuOpener {
        id: menuOpener
        menu: root.currentMenuHandle
    }

    PopupWindow {
        id: menuPopup
        visible: root.popupOpen && root.activeAnchorItem !== null && root.currentMenuHandle !== null
        grabFocus: true
        color: "transparent"
        implicitWidth: Theme.popupWidthCompact + 24
        implicitHeight: Math.min(Math.round(420 * Theme.uiScale), menuBody.implicitHeight + 24) + 28

        onVisibleChanged: {
            if (visible) {
                menuFrame.forceActiveFocus();
            } else if (root.popupOpen) {
                root.closeRequested();
            }
        }

        anchor {
            item: root.activeAnchorItem ?? root
            edges: Edges.Bottom | Edges.Right
            gravity: Edges.Bottom | Edges.Left
            margins.top: 8
            margins.right: -12
        }

        RectangularShadow {
            anchors.fill: menuFrame
            offset.x: 0
            offset.y: 6
            radius: menuFrame.radius
            blur: 20
            spread: 0
            color: Qt.rgba(0, 0, 0, 0.48)
            opacity: menuFrame.opacity
        }

        Rectangle {
            id: menuFrame
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            anchors.topMargin: 6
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
                id: menuBody
                anchors.fill: parent
                anchors.margins: 12
                spacing: 6

                // Header (app name or submenu back button)
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Theme.pillHeight + 2
                    radius: Theme.pillRadius
                    color: (root.inSubmenu && backArea.containsMouse) ? Theme.bgSelected : "transparent"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 6
                        anchors.rightMargin: 6
                        spacing: 6

                        Text {
                            visible: root.inSubmenu
                            text: "←"
                            font.family: Theme.monoFont
                            font.pointSize: Theme.fontSizeSmall
                            font.weight: Font.Bold
                            color: Theme.blue
                        }

                        Text {
                            Layout.fillWidth: true
                            text: root.headerTitle()
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pointSize: Theme.fontSizeSmall
                            font.weight: Font.DemiBold
                            color: root.inSubmenu ? Theme.blue : Theme.fgMuted
                        }
                    }

                    MouseArea {
                        id: backArea
                        anchors.fill: parent
                        enabled: root.inSubmenu
                        hoverEnabled: root.inSubmenu
                        cursorShape: root.inSubmenu ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: root.popSubmenu()
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: Theme.border
                }

                // Menu items list
                Flickable {
                    Layout.fillWidth: true
                    implicitHeight: Math.min(340, entriesCol.implicitHeight)
                    contentHeight: entriesCol.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    ColumnLayout {
                        id: entriesCol
                        width: parent.width
                        spacing: 4

                        Repeater {
                            model: menuOpener.children

                            delegate: Item {
                                id: entryWrapper
                                required property QsMenuEntry modelData

                                Layout.fillWidth: true
                                implicitHeight: modelData.isSeparator ? 11 : (Theme.pillHeight + 6)

                                // Separator
                                Rectangle {
                                    visible: entryWrapper.modelData.isSeparator
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.leftMargin: 6
                                    anchors.rightMargin: 6
                                    anchors.verticalCenter: parent.verticalCenter
                                    height: 1
                                    color: Theme.border
                                }

                                // Menu action / submenu row
                                Rectangle {
                                    visible: !entryWrapper.modelData.isSeparator
                                    anchors.fill: parent
                                    radius: Theme.pillRadius
                                    color: (entryArea.containsMouse && entryWrapper.modelData.enabled)
                                        ? Theme.bgSelected
                                        : "transparent"

                                    Behavior on color {
                                        ColorAnimation { duration: 80 }
                                    }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 8
                                        spacing: 8

                                        // Checkbox / Radio indicator
                                        Rectangle {
                                            visible: entryWrapper.modelData.buttonType !== QsMenuButtonType.None
                                            implicitWidth: 12
                                            implicitHeight: 12
                                            radius: entryWrapper.modelData.buttonType === QsMenuButtonType.RadioButton ? 6 : 3
                                            color: entryWrapper.modelData.checkState === Qt.Checked ? Theme.blue : "transparent"
                                            border.width: 1
                                            border.color: entryWrapper.modelData.checkState === Qt.Checked ? Theme.blue : Theme.fgDim

                                            Rectangle {
                                                visible: entryWrapper.modelData.checkState === Qt.Checked
                                                anchors.centerIn: parent
                                                width: entryWrapper.modelData.buttonType === QsMenuButtonType.RadioButton ? 4 : 6
                                                height: width
                                                radius: width / 2
                                                color: Theme.onAccent
                                            }
                                        }

                                        // Optional item icon
                                        IconImage {
                                            visible: entryWrapper.modelData.icon.length > 0
                                            source: entryWrapper.modelData.icon
                                            implicitSize: Theme.iconSize
                                            mipmap: true
                                        }

                                        // Label
                                        Text {
                                            Layout.fillWidth: true
                                            text: entryWrapper.modelData.text
                                            elide: Text.ElideRight
                                            font.family: Theme.fontFamily
                                            font.pointSize: Theme.fontSizeSmall
                                            color: entryWrapper.modelData.enabled ? Theme.fg : Theme.fgDim
                                        }

                                        // Submenu chevron
                                        Text {
                                            visible: entryWrapper.modelData.hasChildren
                                            text: "›"
                                            font.family: Theme.monoFont
                                            font.pointSize: Theme.fontSize
                                            font.weight: Font.Bold
                                            color: Theme.fgMuted
                                        }
                                    }

                                    MouseArea {
                                        id: entryArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        enabled: entryWrapper.modelData.enabled && !entryWrapper.modelData.isSeparator
                                        cursorShape: Qt.PointingHandCursor

                                        onClicked: {
                                            if (entryWrapper.modelData.hasChildren) {
                                                root.pushSubmenu(entryWrapper.modelData);
                                            } else {
                                                entryWrapper.modelData.triggered();
                                                root.closeRequested();
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
