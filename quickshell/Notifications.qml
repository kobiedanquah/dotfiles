pragma Singleton

import Quickshell
import Quickshell.Services.Notifications
import QtQuick

Singleton {
    id: root

    property bool dnd: false
    property var history: []
    property var popups: []
    property int unreadCount: 0
    property int maxPopups: 5

    function resolveIcon(n) {
        if (!n) return "";
        if (n.image && n.image.length > 0) return n.image;
        if (n.appIcon && n.appIcon.length > 0) {
            if (n.appIcon.startsWith("/") || n.appIcon.startsWith("file:") || n.appIcon.startsWith("image:")) {
                return n.appIcon;
            }
            return Quickshell.iconPath(n.appIcon, true);
        }
        return "";
    }

    function formatTime(dateObj) {
        if (!dateObj) return "";
        return Qt.formatDateTime(dateObj, "HH:mm");
    }

    function wrapNotification(n) {
        return {
            id: n.id,
            notification: n,
            receivedAt: new Date()
        };
    }

    function handleIncoming(n) {
        if (!n) return;

        n.tracked = true;
        const entry = wrapNotification(n);

        // Clean up automatically if the sender closes/replaces the notification
        n.closed.connect(() => {
            root.removeById(n.id);
        });

        // Replace existing entry with same ID if present
        const filteredHistory = root.history.filter(item => item.id !== n.id);
        if (!n.transient) {
            root.history = [entry].concat(filteredHistory);
            root.unreadCount++;
        } else {
            root.history = filteredHistory;
        }

        const isCritical = n.urgency === NotificationUrgency.Critical;
        if (!root.dnd || isCritical) {
            const filteredPopups = root.popups.filter(item => item.id !== n.id);
            root.popups = [entry].concat(filteredPopups).slice(0, root.maxPopups);
        }
    }

    function removeById(id) {
        root.popups = root.popups.filter(item => item.id !== id);
        root.history = root.history.filter(item => item.id !== id);
    }

    function dismissPopup(id) {
        const entry = root.popups.find(item => item.id === id);
        root.popups = root.popups.filter(item => item.id !== id);
        if (entry && entry.notification && entry.notification.transient) {
            entry.notification.expire();
        }
    }

    function dismissNotification(id) {
        const entry = root.history.find(item => item.id === id) || root.popups.find(item => item.id === id);
        root.removeById(id);
        if (entry && entry.notification) {
            entry.notification.dismiss();
        }
    }

    function clearAll() {
        const all = root.history.slice();
        root.popups = [];
        root.history = [];
        root.unreadCount = 0;
        for (const item of all) {
            if (item && item.notification) {
                item.notification.dismiss();
            }
        }
    }

    function markAllRead() {
        root.unreadCount = 0;
    }

    Component.onCompleted: {
        // Re-adopt tracked notifications after Quickshell hot-reload
        const existing = server.trackedNotifications ? server.trackedNotifications.values : [];
        if (existing.length > 0) {
            const restored = [];
            for (let i = existing.length - 1; i >= 0; i--) {
                const n = existing[i];
                if (!n || n.transient) continue;
                n.closed.connect(() => root.removeById(n.id));
                restored.push(wrapNotification(n));
            }
            root.history = restored;
        }
    }

    NotificationServer {
        id: server
        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        bodyMarkupSupported: false
        actionsSupported: true
        imageSupported: true

        onNotification: n => root.handleIncoming(n)
    }
}
