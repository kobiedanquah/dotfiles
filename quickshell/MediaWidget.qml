pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Widgets
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts

Rectangle {
    id: root

    property bool popupOpen: false
    signal toggleRequested()
    signal closeRequested()

    property string selectedDbusName: ""

    readonly property var activePlayers: {
        const list = Mpris.players ? Mpris.players.values : [];
        return list.filter(p => {
            if (!p) return false;
            const isPlaying = p.playbackState === MprisPlaybackState.Playing;
            const isPaused = p.playbackState === MprisPlaybackState.Paused;
            if (!isPlaying && !isPaused) return false;
            return isPlaying || (p.trackTitle && p.trackTitle.length > 0);
        });
    }

    readonly property MprisPlayer activePlayer: {
        if (activePlayers.length === 0) return null;
        if (selectedDbusName.length > 0) {
            const pinned = activePlayers.find(p => p.dbusName === selectedDbusName);
            if (pinned) return pinned;
        }
        const playing = activePlayers.find(p => p.playbackState === MprisPlaybackState.Playing);
        return playing ?? activePlayers[0];
    }

    readonly property bool hasMedia: activePlayer !== null
    readonly property bool isPlaying: hasMedia && activePlayer.playbackState === MprisPlaybackState.Playing
    readonly property bool hasProgress: hasMedia && activePlayer.positionSupported && activePlayer.lengthSupported && activePlayer.length > 0
    property int maxTitleWidth: Math.round(150 * Theme.uiScale)

    function cleanSingleLine(str) {
        if (!str) return "";
        return String(str).replace(/[\r\n\t]+/g, " ").replace(/\s{2,}/g, " ").trim();
    }

    onHasMediaChanged: {
        if (!hasMedia && popupOpen) root.closeRequested();
    }

    function formatDuration(seconds) {
        if (!seconds || isNaN(seconds) || seconds < 0) return "0:00";
        const total = Math.floor(seconds);
        const hours = Math.floor(total / 3600);
        const mins = Math.floor((total % 3600) / 60);
        const secs = total % 60;
        const pad = n => n < 10 ? ("0" + n) : String(n);
        if (hours > 0) return `${hours}:${pad(mins)}:${pad(secs)}`;
        return `${mins}:${pad(secs)}`;
    }

    function cycleLoop(player) {
        if (!player || !player.loopSupported) return;
        switch (player.loopState) {
        case MprisLoopState.None:
            player.loopState = MprisLoopState.Playlist;
            break;
        case MprisLoopState.Playlist:
            player.loopState = MprisLoopState.Track;
            break;
        default:
            player.loopState = MprisLoopState.None;
            break;
        }
    }

    // Refresh MPRIS playback position (1s while popup open, 2s for bar progress underline)
    Timer {
        running: root.isPlaying && root.hasProgress
        interval: root.popupOpen ? 1000 : 2000
        repeat: true
        onTriggered: {
            if (root.activePlayer) root.activePlayer.positionChanged();
        }
    }

    visible: hasMedia
    implicitHeight: Theme.pillHeight
    implicitWidth: pillRow.implicitWidth + Math.round(12 * Theme.uiScale)
    radius: Theme.pillRadius
    clip: true
    color: (popupOpen || hoverArea.containsMouse) ? Theme.bgSelected : "transparent"
    border.width: popupOpen ? 1 : 0
    border.color: Theme.blue

    Behavior on color {
        ColorAnimation { duration: 120 }
    }

    MouseArea {
        id: hoverArea
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
    }

    RowLayout {
        id: pillRow
        anchors.centerIn: parent
        spacing: 6

        // Track title + mini album art (click opens media popup, right-click toggles play/pause)
        RowLayout {
            id: titleGroup
            spacing: 6

            // Mini rounded album art (falls back to music note glyph)
            ClippingRectangle {
                implicitWidth: Math.round(18 * Theme.uiScale)
                implicitHeight: Math.round(18 * Theme.uiScale)
                radius: 4
                color: barArtImg.status === Image.Ready ? Theme.bgSurface : "transparent"

                Image {
                    id: barArtImg
                    anchors.fill: parent
                    source: (root.activePlayer && root.activePlayer.trackArtUrl) ? root.activePlayer.trackArtUrl : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    smooth: true
                    sourceSize.width: 48
                    sourceSize.height: 48
                    visible: status === Image.Ready
                }

                Text {
                    visible: barArtImg.status !== Image.Ready
                    anchors.centerIn: parent
                    text: String.fromCodePoint(0xF0388) // nf-md-music_note
                    font.family: Theme.monoFont
                    font.pointSize: Theme.fontSizeSmall
                    color: root.isPlaying ? Theme.blue : Theme.fgDim

                    Behavior on color {
                        ColorAnimation { duration: 120 }
                    }
                }
            }

            Text {
                id: barTitle
                Layout.preferredWidth: Math.min(implicitWidth, root.maxTitleWidth)
                Layout.maximumWidth: root.maxTitleWidth
                textFormat: Text.PlainText
                maximumLineCount: 1
                elide: Text.ElideRight
                text: {
                    if (!root.activePlayer) return "";
                    const title = root.cleanSingleLine(root.activePlayer.trackTitle);
                    if (title.length > 0) return title;
                    return root.cleanSingleLine(root.activePlayer.identity) || "Media";
                }
                font.family: Theme.fontFamily
                font.pointSize: Theme.fontSizeSmall
                font.weight: root.isPlaying ? Font.Medium : Font.Normal
                color: root.isPlaying ? Theme.fg : Theme.fgMuted
            }
        }

        // Inline transport buttons
        RowLayout {
            id: inlineControls
            spacing: 2

            // Previous
            Rectangle {
                visible: root.hasMedia && root.activePlayer.canGoPrevious
                implicitWidth: Math.round(20 * Theme.uiScale)
                implicitHeight: Theme.pillHeight - 4
                radius: 4
                color: prevBarArea.containsMouse ? Theme.bgSurface : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: String.fromCodePoint(0xF04AE) // nf-md-skip_previous
                    font.family: Theme.monoFont
                    font.pointSize: Theme.fontSize
                    color: prevBarArea.containsMouse ? Theme.fg : Theme.fgMuted
                }

                MouseArea {
                    id: prevBarArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.activePlayer) root.activePlayer.previous();
                    }
                }
            }

            // Play / Pause
            Rectangle {
                visible: root.hasMedia && root.activePlayer.canTogglePlaying
                implicitWidth: Math.round(22 * Theme.uiScale)
                implicitHeight: Theme.pillHeight - 4
                radius: 4
                color: playBarArea.containsMouse ? Theme.bgSurface : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: root.isPlaying
                        ? String.fromCodePoint(0xF03E4) // nf-md-pause
                        : String.fromCodePoint(0xF040A) // nf-md-play
                    font.family: Theme.monoFont
                    font.pointSize: Theme.fontSize
                    color: root.isPlaying ? Theme.blue : Theme.fg
                }

                MouseArea {
                    id: playBarArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.activePlayer) root.activePlayer.togglePlaying();
                    }
                }
            }

            // Next
            Rectangle {
                visible: root.hasMedia && root.activePlayer.canGoNext
                implicitWidth: Math.round(20 * Theme.uiScale)
                implicitHeight: Theme.pillHeight - 4
                radius: 4
                color: nextBarArea.containsMouse ? Theme.bgSurface : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: String.fromCodePoint(0xF04AD) // nf-md-skip_next
                    font.family: Theme.monoFont
                    font.pointSize: Theme.fontSize
                    color: nextBarArea.containsMouse ? Theme.fg : Theme.fgMuted
                }

                MouseArea {
                    id: nextBarArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.activePlayer) root.activePlayer.next();
                    }
                }
            }
        }
    }

    // Thin 2px playback progress underline along bottom of bar widget
    Rectangle {
        visible: root.hasProgress
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: 6
        anchors.rightMargin: 6
        height: 2
        radius: 1
        color: Qt.rgba(Theme.border.r, Theme.border.g, Theme.border.b, 0.5)

        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            radius: 1
            width: {
                if (!root.activePlayer || root.activePlayer.length <= 0) return 0;
                const ratio = Math.max(0, Math.min(1, root.activePlayer.position / root.activePlayer.length));
                return Math.round(parent.width * ratio);
            }
            color: root.isPlaying ? Theme.blue : Theme.fgDim

            Behavior on width {
                NumberAnimation { duration: 250; easing.type: Easing.OutCubic }
            }
        }
    }

    // Click target over the title area to open/close popup (right-click toggles playback)
    MouseArea {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: pillRow.x + titleGroup.width + 4
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton

        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                if (root.activePlayer && root.activePlayer.canTogglePlaying) {
                    root.activePlayer.togglePlaying();
                }
            } else {
                root.toggleRequested();
            }
        }
    }

    PopupWindow {
        id: popup
        visible: root.popupOpen && root.hasMedia
        grabFocus: true
        color: "transparent"
        implicitWidth: Theme.popupWidth + 24
        implicitHeight: popupBody.implicitHeight + 32 + Theme.popupTopOffset + 22

        onVisibleChanged: {
            if (visible) {
                if (root.activePlayer) root.activePlayer.positionChanged();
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

                // Player switcher row (when 2+ active players are running)
                RowLayout {
                    visible: root.activePlayers.length > 1
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: root.activePlayers

                        delegate: Rectangle {
                            id: playerTab
                            required property MprisPlayer modelData
                            readonly property bool selected: root.activePlayer !== null && root.activePlayer.dbusName === modelData.dbusName

                            Layout.fillWidth: true
                            implicitHeight: Theme.pillHeight - 2
                            radius: Theme.pillRadius
                            color: selected ? Theme.bgFocus : (pTabArea.containsMouse ? Theme.bgSelected : Theme.bgSurface)
                            border.width: selected ? 1 : 0
                            border.color: Theme.blue

                            Text {
                                anchors.centerIn: parent
                                width: parent.width - 10
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                text: playerTab.modelData.identity || "Player"
                                font.family: Theme.fontFamily
                                font.pointSize: Theme.fontSizeCaption
                                font.weight: playerTab.selected ? Font.DemiBold : Font.Normal
                                color: playerTab.selected ? Theme.fg : Theme.fgMuted
                            }

                            MouseArea {
                                id: pTabArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.selectedDbusName = playerTab.modelData.dbusName
                            }
                        }
                    }
                }

                // Artwork + Track metadata
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    // Album art (or fallback music tile)
                    ClippingRectangle {
                        implicitWidth: Math.round(64 * Theme.uiScale)
                        implicitHeight: Math.round(64 * Theme.uiScale)
                        radius: Theme.pillRadius
                        color: Theme.bgSurface

                        Image {
                            id: artImg
                            anchors.fill: parent
                            source: (root.activePlayer && root.activePlayer.trackArtUrl) ? root.activePlayer.trackArtUrl : ""
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            smooth: true
                            visible: status === Image.Ready
                        }

                        Text {
                            visible: artImg.status !== Image.Ready
                            anchors.centerIn: parent
                            text: String.fromCodePoint(0xF0388) // nf-md-music_note
                            font.family: Theme.monoFont
                            font.pointSize: Theme.fontSizeLarge * 1.4
                            color: Theme.fgDim
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3

                        // Player identity badge (click to focus player window if supported)
                        Text {
                            visible: root.activePlayer !== null && root.activePlayer.identity.length > 0
                            text: root.activePlayer ? root.activePlayer.identity : ""
                            font.family: Theme.fontFamily
                            font.pointSize: Theme.fontSizeCaption
                            color: (raiseArea.containsMouse && root.activePlayer && root.activePlayer.canRaise) ? Theme.blue : Theme.fgDim

                            MouseArea {
                                id: raiseArea
                                anchors.fill: parent
                                enabled: root.activePlayer !== null && root.activePlayer.canRaise
                                hoverEnabled: enabled
                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: {
                                    if (root.activePlayer) {
                                        root.activePlayer.raise();
                                        root.closeRequested();
                                    }
                                }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            textFormat: Text.PlainText
                            text: (root.activePlayer && root.activePlayer.trackTitle) ? root.cleanSingleLine(root.activePlayer.trackTitle) : "Unknown Track"
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pointSize: Theme.fontSize
                            font.weight: Font.DemiBold
                            color: Theme.fg
                        }

                        Text {
                            visible: root.activePlayer !== null && root.activePlayer.trackArtist.length > 0
                            Layout.fillWidth: true
                            textFormat: Text.PlainText
                            text: root.activePlayer ? root.cleanSingleLine(root.activePlayer.trackArtist) : ""
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pointSize: Theme.fontSizeSmall
                            color: Theme.cyan
                        }

                        Text {
                            visible: root.activePlayer !== null && root.activePlayer.trackAlbum.length > 0
                            Layout.fillWidth: true
                            textFormat: Text.PlainText
                            text: root.activePlayer ? root.cleanSingleLine(root.activePlayer.trackAlbum) : ""
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pointSize: Theme.fontSizeCaption
                            color: Theme.fgDim
                        }
                    }
                }

                // Seek bar & timestamps
                ColumnLayout {
                    visible: root.hasProgress
                    Layout.fillWidth: true
                    spacing: 4

                    VolumeSlider {
                        Layout.fillWidth: true
                        value: root.activePlayer ? Math.max(0, Math.min(root.activePlayer.length, root.activePlayer.position)) : 0
                        maxValue: (root.activePlayer && root.activePlayer.length > 0) ? root.activePlayer.length : 1
                        stepSize: 5.0
                        interactive: root.activePlayer !== null && root.activePlayer.canSeek
                        accentColor: Theme.blue
                        onMoved: newPos => {
                            if (root.activePlayer && root.activePlayer.canSeek) {
                                root.activePlayer.position = newPos;
                                root.activePlayer.positionChanged();
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            text: root.activePlayer ? root.formatDuration(root.activePlayer.position) : "0:00"
                            font.family: Theme.monoFont
                            font.pointSize: Theme.fontSizeCaption
                            color: Theme.fgMuted
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: root.activePlayer ? root.formatDuration(root.activePlayer.length) : "0:00"
                            font.family: Theme.monoFont
                            font.pointSize: Theme.fontSizeCaption
                            color: Theme.fgDim
                        }
                    }
                }

                // Transport controls row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Item { Layout.fillWidth: true }

                    // Shuffle
                    Rectangle {
                        visible: root.hasMedia && root.activePlayer.shuffleSupported
                        implicitWidth: Theme.pillHeight + 4
                        implicitHeight: Theme.pillHeight + 4
                        radius: Theme.pillRadius
                        color: (root.activePlayer && root.activePlayer.shuffle)
                            ? Theme.bgFocus
                            : (shuffleArea.containsMouse ? Theme.bgSelected : "transparent")

                        Text {
                            anchors.centerIn: parent
                            text: String.fromCodePoint(0xF049D) // nf-md-shuffle
                            font.family: Theme.monoFont
                            font.pointSize: Theme.fontSize
                            color: (root.activePlayer && root.activePlayer.shuffle) ? Theme.blue : Theme.fgMuted
                        }

                        MouseArea {
                            id: shuffleArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.activePlayer) root.activePlayer.shuffle = !root.activePlayer.shuffle;
                            }
                        }
                    }

                    // Previous
                    Rectangle {
                        implicitWidth: Theme.pillHeight + 6
                        implicitHeight: Theme.pillHeight + 6
                        radius: Theme.pillRadius
                        opacity: (root.activePlayer && root.activePlayer.canGoPrevious) ? 1.0 : 0.35
                        color: prevArea.containsMouse ? Theme.bgSelected : Theme.bgSurface

                        Text {
                            anchors.centerIn: parent
                            text: String.fromCodePoint(0xF04AE) // nf-md-skip_previous
                            font.family: Theme.monoFont
                            font.pointSize: Theme.iconPointSize
                            color: Theme.fg
                        }

                        MouseArea {
                            id: prevArea
                            anchors.fill: parent
                            enabled: root.activePlayer !== null && root.activePlayer.canGoPrevious
                            hoverEnabled: enabled
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: root.activePlayer.previous()
                        }
                    }

                    // Primary Play / Pause button
                    Rectangle {
                        implicitWidth: Theme.pillHeight + 14
                        implicitHeight: Theme.pillHeight + 10
                        radius: Theme.pillRadius
                        color: playArea.containsMouse ? Theme.cyan : Theme.blue

                        Behavior on color {
                            ColorAnimation { duration: 100 }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: root.isPlaying
                                ? String.fromCodePoint(0xF03E4) // nf-md-pause
                                : String.fromCodePoint(0xF040A) // nf-md-play
                            font.family: Theme.monoFont
                            font.pointSize: Theme.iconPointSize * 1.15
                            color: Theme.onAccent
                        }

                        MouseArea {
                            id: playArea
                            anchors.fill: parent
                            enabled: root.activePlayer !== null && root.activePlayer.canTogglePlaying
                            hoverEnabled: enabled
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: root.activePlayer.togglePlaying()
                        }
                    }

                    // Next
                    Rectangle {
                        implicitWidth: Theme.pillHeight + 6
                        implicitHeight: Theme.pillHeight + 6
                        radius: Theme.pillRadius
                        opacity: (root.activePlayer && root.activePlayer.canGoNext) ? 1.0 : 0.35
                        color: nextArea.containsMouse ? Theme.bgSelected : Theme.bgSurface

                        Text {
                            anchors.centerIn: parent
                            text: String.fromCodePoint(0xF04AD) // nf-md-skip_next
                            font.family: Theme.monoFont
                            font.pointSize: Theme.iconPointSize
                            color: Theme.fg
                        }

                        MouseArea {
                            id: nextArea
                            anchors.fill: parent
                            enabled: root.activePlayer !== null && root.activePlayer.canGoNext
                            hoverEnabled: enabled
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: root.activePlayer.next()
                        }
                    }

                    // Loop mode
                    Rectangle {
                        visible: root.hasMedia && root.activePlayer.loopSupported
                        implicitWidth: Theme.pillHeight + 4
                        implicitHeight: Theme.pillHeight + 4
                        radius: Theme.pillRadius
                        color: (root.activePlayer && root.activePlayer.loopState !== MprisLoopState.None)
                            ? Theme.bgFocus
                            : (loopArea.containsMouse ? Theme.bgSelected : "transparent")

                        Text {
                            anchors.centerIn: parent
                            text: (root.activePlayer && root.activePlayer.loopState === MprisLoopState.Track)
                                ? String.fromCodePoint(0xF0458) // nf-md-repeat_once
                                : String.fromCodePoint(0xF0456) // nf-md-repeat
                            font.family: Theme.monoFont
                            font.pointSize: Theme.fontSize
                            color: (root.activePlayer && root.activePlayer.loopState !== MprisLoopState.None) ? Theme.blue : Theme.fgMuted
                        }

                        MouseArea {
                            id: loopArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.cycleLoop(root.activePlayer)
                        }
                    }

                    Item { Layout.fillWidth: true }
                }
            }
        }
    }
}
