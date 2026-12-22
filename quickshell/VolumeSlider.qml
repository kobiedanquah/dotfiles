import QtQuick

Item {
    id: root

    property real value: 0.0
    property real maxValue: 1.0
    property real stepSize: 0.05
    property bool interactive: true
    property color accentColor: Theme.blue
    property bool muted: false

    signal moved(real newValue)

    implicitHeight: 20
    implicitWidth: 160

    readonly property real visualRatio: Math.max(0, Math.min(1, value / maxValue))

    function updateFromX(mouseX) {
        const clamped = Math.max(0, Math.min(track.width, mouseX));
        const ratio = track.width > 0 ? clamped / track.width : 0;
        const next = Math.round(ratio * maxValue * 100) / 100;
        root.moved(next);
    }

    Rectangle {
        id: track
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        height: 6
        radius: 3
        color: Theme.bgSurface

        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: Math.round(parent.width * root.visualRatio)
            radius: 3
            color: root.muted ? Theme.fgDim : root.accentColor
        }
    }

    Rectangle {
        id: thumb
        visible: root.interactive
        width: dragArea.pressed ? 14 : (dragArea.containsMouse ? 13 : 12)
        height: width
        radius: width / 2
        anchors.verticalCenter: track.verticalCenter
        x: Math.max(0, Math.min(track.width - width, Math.round(track.width * root.visualRatio - width / 2)))
        color: root.muted ? Theme.fgMuted : Theme.fg
        border.width: 2
        border.color: root.muted ? Theme.fgDim : root.accentColor

        Behavior on width {
            NumberAnimation { duration: 80 }
        }
    }

    MouseArea {
        id: dragArea
        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: root.interactive
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
        preventStealing: true

        onPressed: mouse => root.updateFromX(mouse.x)
        onPositionChanged: mouse => {
            if (pressed) root.updateFromX(mouse.x);
        }
        onWheel: wheel => {
            const step = wheel.angleDelta.y > 0 ? root.stepSize : -root.stepSize;
            const next = Math.max(0, Math.min(root.maxValue, Math.round((root.value + step) * 100) / 100));
            root.moved(next);
        }
    }
}
