pragma ComponentBehavior: Bound

import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    property int activeTab: 0 // 0 = Output, 1 = Input, 2 = Apps

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property bool hasInput: source !== null && source.ready && source.audio !== null
    readonly property bool inputMuted: hasInput ? source.audio.muted : false
    readonly property real inputVolume: hasInput ? Math.max(0, source.audio.volume) : 0
    readonly property int inputPercent: Math.round(inputVolume * 100)

    readonly property var audioSinks: {
        const list = Pipewire.nodes ? Pipewire.nodes.values : [];
        return list.filter(n => n && n.isSink && !n.isStream && n.audio !== null);
    }

    readonly property var audioSources: {
        const list = Pipewire.nodes ? Pipewire.nodes.values : [];
        return list.filter(n => {
            if (!n || n.isSink || n.isStream || n.audio === null) return false;
            const mediaClass = (n.properties && n.properties["media.class"]) ? String(n.properties["media.class"]) : "";
            if (mediaClass.length > 0 && mediaClass.indexOf("Source") === -1) return false;
            return true;
        });
    }

    readonly property var appStreams: {
        const list = Pipewire.nodes ? Pipewire.nodes.values : [];
        return list.filter(n => {
            if (!n || !n.isStream || n.audio === null) return false;
            const mediaClass = (n.properties && n.properties["media.class"]) ? String(n.properties["media.class"]) : "";
            if (mediaClass.indexOf("Input") !== -1) return false;
            return true;
        });
    }

    readonly property var trackedObjects: {
        const objs = [];
        const addUnique = obj => {
            if (obj && objs.indexOf(obj) === -1) objs.push(obj);
        };
        addUnique(sink);
        addUnique(source);
        for (const s of audioSinks) addUnique(s);
        for (const src of audioSources) addUnique(src);
        for (const st of appStreams) addUnique(st);
        return objs;
    }

    function nodeLabel(node) {
        if (!node) return "None";
        if (node.nickname && node.nickname.length > 0) return node.nickname;
        if (node.description && node.description.length > 0) return node.description;
        return node.name || "Audio Device";
    }

    function streamLabel(node) {
        if (!node) return "App";
        const props = node.properties || {};
        const appName = props["application.name"] || node.description || node.name || "App";
        const mediaName = props["media.name"] || "";
        if (mediaName.length > 0 && mediaName !== appName) {
            return `${appName} — ${mediaName}`;
        }
        return String(appName);
    }

    PwObjectTracker {
        objects: root.trackedObjects
    }

    implicitHeight: panelCol.implicitHeight + 28
    radius: Theme.radius
    color: Theme.bg
    border.width: 1
    border.color: Theme.border

    ColumnLayout {
        id: panelCol
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10

        // Tabs: Output | Input | Apps
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Repeater {
                model: [
                    { label: "Output", idx: 0 },
                    { label: "Input", idx: 1 },
                    { label: root.appStreams.length > 0 ? `Apps (${root.appStreams.length})` : "Apps", idx: 2 }
                ]

                delegate: Rectangle {
                    id: tabBtn
                    required property var modelData
                    readonly property bool selected: root.activeTab === modelData.idx

                    Layout.fillWidth: true
                    implicitHeight: Theme.pillHeight
                    radius: Theme.pillRadius
                    color: selected ? Theme.bgFocus : (tabArea.containsMouse ? Theme.bgSelected : Theme.bgSurface)
                    border.width: selected ? 1 : 0
                    border.color: Theme.blue

                    Text {
                        anchors.centerIn: parent
                        text: tabBtn.modelData.label
                        font.family: Theme.fontFamily
                        font.pointSize: Theme.fontSizeCaption
                        font.weight: tabBtn.selected ? Font.DemiBold : Font.Normal
                        color: tabBtn.selected ? Theme.fg : Theme.fgMuted
                    }

                    MouseArea {
                        id: tabArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.activeTab = tabBtn.modelData.idx
                    }
                }
            }
        }

        // TAB 0: Output devices
        Flickable {
            visible: root.activeTab === 0
            Layout.fillWidth: true
            implicitHeight: Math.min(Math.round(210 * Theme.uiScale), outputList.implicitHeight)
            contentHeight: outputList.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: outputList
                width: parent.width
                spacing: 7

                Text {
                    visible: root.audioSinks.length === 0
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: "No output devices found"
                    font.family: Theme.fontFamily
                    font.pointSize: Theme.fontSizeSmall
                    color: Theme.fgDim
                }

                Repeater {
                    model: root.audioSinks

                    delegate: Rectangle {
                        id: sinkItem
                        required property PwNode modelData
                        readonly property bool isDefault: root.sink !== null && root.sink.id === modelData.id

                        Layout.fillWidth: true
                        implicitHeight: Theme.pillHeight + 8
                        radius: Theme.pillRadius
                        color: isDefault ? Theme.bgFocus : (sinkArea.containsMouse ? Theme.bgSelected : Theme.bgSurface)
                        border.width: isDefault ? 1 : 0
                        border.color: Theme.blue

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 8

                            Rectangle {
                                implicitWidth: 7
                                implicitHeight: 7
                                radius: 4
                                color: sinkItem.isDefault ? Theme.blue : Theme.fgDim
                            }

                            Text {
                                Layout.fillWidth: true
                                text: root.nodeLabel(sinkItem.modelData)
                                elide: Text.ElideRight
                                font.family: Theme.fontFamily
                                font.pointSize: Theme.fontSizeSmall
                                font.weight: sinkItem.isDefault ? Font.DemiBold : Font.Normal
                                color: sinkItem.isDefault ? Theme.fg : Theme.fgMuted
                            }
                        }

                        MouseArea {
                            id: sinkArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Pipewire.preferredDefaultAudioSink = sinkItem.modelData
                        }
                    }
                }
            }
        }

        // TAB 1: Input (Microphone)
        ColumnLayout {
            visible: root.activeTab === 1
            Layout.fillWidth: true
            spacing: 8

            RowLayout {
                visible: root.hasInput
                Layout.fillWidth: true
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    text: root.nodeLabel(root.source)
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pointSize: Theme.fontSizeCaption
                    color: Theme.fgMuted
                }

                Rectangle {
                    implicitHeight: Theme.pillHeight - 2
                    implicitWidth: micMuteLabel.implicitWidth + Theme.pillPaddingH
                    radius: Theme.pillRadius
                    color: root.inputMuted
                        ? Theme.red
                        : (micMuteArea.containsMouse ? Theme.bgSelected : Theme.bgSurface)

                    Text {
                        id: micMuteLabel
                        anchors.centerIn: parent
                        text: root.inputMuted ? "Muted" : "Mute"
                        font.family: Theme.fontFamily
                        font.pointSize: Theme.fontSizeCaption
                        font.weight: Font.Medium
                        color: root.inputMuted ? Theme.onAccent : Theme.fgMuted
                    }

                    MouseArea {
                        id: micMuteArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.hasInput) root.source.audio.muted = !root.source.audio.muted;
                        }
                    }
                }
            }

            RowLayout {
                visible: root.hasInput
                Layout.fillWidth: true
                spacing: 8

                VolumeSlider {
                    Layout.fillWidth: true
                    value: root.inputVolume
                    maxValue: 1.0
                    muted: root.inputMuted
                    accentColor: Theme.cyan
                    onMoved: newValue => {
                        if (!root.hasInput) return;
                        if (newValue > 0 && root.source.audio.muted) root.source.audio.muted = false;
                        root.source.audio.volume = newValue;
                    }
                }

                Text {
                    Layout.preferredWidth: Math.round(42 * Theme.uiScale)
                    horizontalAlignment: Text.AlignRight
                    text: `${root.inputPercent}%`
                    font.family: Theme.monoFont
                    font.pointSize: Theme.fontSizeSmall
                    color: root.inputMuted ? Theme.red : Theme.fg
                }
            }

            Flickable {
                Layout.fillWidth: true
                implicitHeight: Math.min(Math.round(160 * Theme.uiScale), inputList.implicitHeight)
                contentHeight: inputList.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                ColumnLayout {
                    id: inputList
                    width: parent.width
                    spacing: 7

                    Text {
                        visible: root.audioSources.length === 0
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: "No input devices found"
                        font.family: Theme.fontFamily
                        font.pointSize: Theme.fontSizeSmall
                        color: Theme.fgDim
                    }

                    Repeater {
                        model: root.audioSources

                        delegate: Rectangle {
                            id: srcItem
                            required property PwNode modelData
                            readonly property bool isDefault: root.source !== null && root.source.id === modelData.id

                            Layout.fillWidth: true
                            implicitHeight: Theme.pillHeight + 8
                            radius: Theme.pillRadius
                            color: isDefault ? Theme.bgFocus : (srcArea.containsMouse ? Theme.bgSelected : Theme.bgSurface)
                            border.width: isDefault ? 1 : 0
                            border.color: Theme.cyan

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 8

                                Rectangle {
                                    implicitWidth: 7
                                    implicitHeight: 7
                                    radius: 4
                                    color: srcItem.isDefault ? Theme.cyan : Theme.fgDim
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: root.nodeLabel(srcItem.modelData)
                                    elide: Text.ElideRight
                                    font.family: Theme.fontFamily
                                    font.pointSize: Theme.fontSizeSmall
                                    font.weight: srcItem.isDefault ? Font.DemiBold : Font.Normal
                                    color: srcItem.isDefault ? Theme.fg : Theme.fgMuted
                                }
                            }

                            MouseArea {
                                id: srcArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Pipewire.preferredDefaultAudioSource = srcItem.modelData
                            }
                        }
                    }
                }
            }
        }

        // TAB 2: Per-app playback streams
        Flickable {
            visible: root.activeTab === 2
            Layout.fillWidth: true
            implicitHeight: Math.min(Math.round(210 * Theme.uiScale), streamList.implicitHeight)
            contentHeight: streamList.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: streamList
                width: parent.width
                spacing: 8

                Text {
                    visible: root.appStreams.length === 0
                    Layout.fillWidth: true
                    Layout.topMargin: 6
                    Layout.bottomMargin: 6
                    horizontalAlignment: Text.AlignHCenter
                    text: "No active audio streams"
                    font.family: Theme.fontFamily
                    font.pointSize: Theme.fontSizeSmall
                    color: Theme.fgDim
                }

                Repeater {
                    model: root.appStreams

                    delegate: Rectangle {
                        id: streamCard
                        required property PwNode modelData
                        readonly property bool ready: modelData.ready && modelData.audio !== null
                        readonly property bool isMuted: ready ? modelData.audio.muted : false
                        readonly property real vol: ready ? Math.max(0, modelData.audio.volume) : 0
                        readonly property int pct: Math.round(vol * 100)

                        Layout.fillWidth: true
                        implicitHeight: streamCol.implicitHeight + 14
                        radius: Theme.pillRadius
                        color: Theme.bgSurface

                        ColumnLayout {
                            id: streamCol
                            anchors.fill: parent
                            anchors.margins: 7
                            spacing: 4

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Text {
                                    Layout.fillWidth: true
                                    text: root.streamLabel(streamCard.modelData)
                                    elide: Text.ElideRight
                                    font.family: Theme.fontFamily
                                    font.pointSize: Theme.fontSizeSmall
                                    font.weight: Font.Medium
                                    color: Theme.fg
                                }

                                Rectangle {
                                    implicitHeight: Theme.pillHeight - 4
                                    implicitWidth: sMuteLabel.implicitWidth + 10
                                    radius: 4
                                    color: streamCard.isMuted ? Theme.red : Theme.bgDark

                                    Text {
                                        id: sMuteLabel
                                        anchors.centerIn: parent
                                        text: streamCard.isMuted ? "Muted" : "Mute"
                                        font.family: Theme.fontFamily
                                        font.pointSize: Theme.fontSizeCaption
                                        color: streamCard.isMuted ? Theme.onAccent : Theme.fgMuted
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (streamCard.ready) {
                                                streamCard.modelData.audio.muted = !streamCard.modelData.audio.muted;
                                            }
                                        }
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                VolumeSlider {
                                    Layout.fillWidth: true
                                    value: streamCard.vol
                                    maxValue: 1.0
                                    muted: streamCard.isMuted
                                    accentColor: Theme.magenta
                                    onMoved: newValue => {
                                        if (!streamCard.ready) return;
                                        if (newValue > 0 && streamCard.modelData.audio.muted) {
                                            streamCard.modelData.audio.muted = false;
                                        }
                                        streamCard.modelData.audio.volume = newValue;
                                    }
                                }

                                Text {
                                    Layout.preferredWidth: Math.round(38 * Theme.uiScale)
                                    horizontalAlignment: Text.AlignRight
                                    text: `${streamCard.pct}%`
                                    font.family: Theme.monoFont
                                    font.pointSize: Theme.fontSizeCaption
                                    color: streamCard.isMuted ? Theme.red : Theme.fgMuted
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
