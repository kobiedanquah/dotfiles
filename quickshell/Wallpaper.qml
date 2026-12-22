import Quickshell
import Quickshell.Wayland
import QtQuick

PanelWindow {
    id: wallWindow

    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "quickshell-wallpaper"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: Theme.bg

    property bool showingA: true
    property url pendingUrl: ""

    function applyWallpaper(url) {
        if (!url || url.toString().length === 0) return;

        if (layerA.source.toString().length === 0 && layerB.source.toString().length === 0) {
            layerA.source = url;
            showingA = true;
            return;
        }

        const activeLayer = showingA ? layerA : layerB;
        if (activeLayer.source === url) return;

        pendingUrl = url;
        const hiddenLayer = showingA ? layerB : layerA;
        if (hiddenLayer.source === url && hiddenLayer.status === Image.Ready) {
            showingA = !showingA;
        } else {
            hiddenLayer.source = url;
        }
    }

    Component.onCompleted: applyWallpaper(Theme.wallpaperUrl)

    Connections {
        target: Theme
        function onWallpaperUrlChanged() {
            wallWindow.applyWallpaper(Theme.wallpaperUrl);
        }
    }

    Image {
        id: layerA
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true
        opacity: wallWindow.showingA ? 1.0 : 0.0
        z: wallWindow.showingA ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: 300; easing.type: Easing.InOutCubic }
        }

        onStatusChanged: {
            if (status === Image.Ready && !wallWindow.showingA && source === wallWindow.pendingUrl) {
                wallWindow.showingA = true;
            }
        }
    }

    Image {
        id: layerB
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true
        opacity: wallWindow.showingA ? 0.0 : 1.0
        z: wallWindow.showingA ? 0 : 1

        Behavior on opacity {
            NumberAnimation { duration: 300; easing.type: Easing.InOutCubic }
        }

        onStatusChanged: {
            if (status === Image.Ready && wallWindow.showingA && source === wallWindow.pendingUrl) {
                wallWindow.showingA = false;
            }
        }
    }
}
