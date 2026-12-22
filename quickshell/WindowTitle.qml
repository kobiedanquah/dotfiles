import QtQuick
import QtQuick.Layouts

Item {
    id: root

    required property string screenName
    readonly property var activeWindow: Niri.activeWindowForOutput(screenName)
    readonly property bool outputFocused: Niri.isOutputFocused(screenName)

    readonly property bool hasContent: Niri.overviewOpen || (activeWindow !== null && (!!activeWindow.app_id || !!activeWindow.title))

    implicitWidth: content.implicitWidth
    implicitHeight: content.implicitHeight
    clip: true

    function formatAppId(appId) {
        if (!appId) return "";
        const parts = appId.split(".");
        const name = parts[parts.length - 1];
        return name.charAt(0).toUpperCase() + name.slice(1);
    }

    RowLayout {
        id: content
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, root.width)
        spacing: 8

        // Overview badge when Niri overview is open
        Rectangle {
            visible: Niri.overviewOpen
            implicitHeight: Theme.pillHeight - 2
            implicitWidth: overviewLabel.implicitWidth + Theme.pillPaddingH
            radius: Theme.pillRadius
            color: Qt.rgba(Theme.magenta.r, Theme.magenta.g, Theme.magenta.b, 0.2)
            border.width: 1
            border.color: Theme.magenta

            Text {
                id: overviewLabel
                anchors.centerIn: parent
                text: "Overview"
                font.family: Theme.fontFamily
                font.pointSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
                color: Theme.magenta
            }
        }

        // App badge
        Rectangle {
            visible: !Niri.overviewOpen && root.activeWindow !== null && !!root.activeWindow.app_id
            implicitHeight: Theme.pillHeight - 2
            implicitWidth: appLabel.implicitWidth + Theme.pillPaddingH
            radius: Theme.pillRadius
            color: root.outputFocused ? Theme.bgFocus : Theme.bgSurface

            Text {
                id: appLabel
                anchors.centerIn: parent
                text: root.activeWindow ? root.formatAppId(root.activeWindow.app_id) : ""
                font.family: Theme.fontFamily
                font.pointSize: Theme.fontSizeSmall
                font.weight: Font.Medium
                color: root.outputFocused ? Theme.cyan : Theme.fgMuted
            }
        }

        // Window title
        Text {
            visible: !Niri.overviewOpen && root.activeWindow !== null && !!root.activeWindow.title
            Layout.fillWidth: true
            Layout.maximumWidth: Math.max(80, root.width - 120)
            text: root.activeWindow ? (root.activeWindow.title ?? "") : ""
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize
            font.weight: root.outputFocused ? Font.Medium : Font.Normal
            color: root.outputFocused ? Theme.fg : Theme.fgMuted
        }
    }
}
