//@ pragma UseQApplication

import Quickshell

ShellRoot {
    Variants {
        model: Quickshell.screens

        delegate: Wallpaper {
            required property var modelData
            screen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        delegate: Bar {
            required property var modelData
            screen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        delegate: NotificationToasts {
            required property var modelData
            screen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        delegate: Osd {
            required property var modelData
            screen: modelData
        }
    }
}
