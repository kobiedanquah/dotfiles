pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property var workspaces: []
    property var windows: ({})
    property var focusedWindowId: null
    property bool overviewOpen: false
    property int revision: 0
    signal workspaceSwitched()

    readonly property var focusedWindow: focusedWindowId !== null ? (windows[focusedWindowId] ?? null) : null

    function workspacesForOutput(outputName) {
        void root.revision;
        return root.workspaces
            .filter(w => w.output === outputName)
            .sort((a, b) => a.idx - b.idx);
    }

    function activeWindowForOutput(outputName) {
        void root.revision;
        const activeWs = root.workspaces.find(w => w.output === outputName && w.is_active);
        if (!activeWs || activeWs.active_window_id === null || activeWs.active_window_id === undefined) {
            return null;
        }
        return root.windows[activeWs.active_window_id] ?? null;
    }

    function isOutputFocused(outputName) {
        void root.revision;
        return root.workspaces.some(w => w.output === outputName && w.is_focused);
    }

    function focusWorkspace(outputName, idx) {
        if (outputName && outputName.length > 0) {
            Quickshell.execDetached([
                "sh", "-c",
                "niri msg action focus-monitor \"$1\" && niri msg action focus-workspace \"$2\"",
                "_", outputName, String(idx)
            ]);
        } else {
            Quickshell.execDetached(["niri", "msg", "action", "focus-workspace", String(idx)]);
        }
    }

    function focusWorkspaceRelative(outputName, direction) {
        const action = direction > 0 ? "focus-workspace-down" : "focus-workspace-up";
        if (outputName && outputName.length > 0) {
            Quickshell.execDetached([
                "sh", "-c",
                "niri msg action focus-monitor \"$1\" && niri msg action \"$2\"",
                "_", outputName, action
            ]);
        } else {
            Quickshell.execDetached(["niri", "msg", "action", action]);
        }
    }

    function toggleOverview() {
        Quickshell.execDetached(["niri", "msg", "action", "toggle-overview"]);
    }

    function normalizeAppKey(name) {
        if (!name) return "";
        return String(name).toLowerCase().replace(/\.desktop$/, "").replace(/[\s._-]+/g, "");
    }

    function findWindowForApp(desktopEntry, appName) {
        void root.revision;
        const candidates = [];
        const addCandidate = raw => {
            if (!raw) return;
            const clean = String(raw).trim().toLowerCase().replace(/\.desktop$/, "");
            if (clean.length === 0) return;
            candidates.push(clean);
            const parts = clean.split(".");
            if (parts.length > 1) candidates.push(parts[parts.length - 1]);
            const norm = normalizeAppKey(clean);
            if (norm.length > 0 && candidates.indexOf(norm) === -1) candidates.push(norm);
        };
        addCandidate(desktopEntry);
        addCandidate(appName);
        if (candidates.length === 0) return null;

        let best = null;
        let bestScore = 0;
        for (const key in root.windows) {
            const w = root.windows[key];
            if (!w || !w.app_id) continue;
            const appId = String(w.app_id).toLowerCase();
            const lastSeg = appId.split(".").pop();
            const normId = normalizeAppKey(appId);
            const normLast = normalizeAppKey(lastSeg);

            let score = 0;
            for (const c of candidates) {
                if (appId === c) {
                    score = Math.max(score, 4);
                } else if (lastSeg === c || normId === c || normLast === c) {
                    score = Math.max(score, 3);
                } else if (c.length >= 3 && (appId.indexOf(c) !== -1 || normId.indexOf(c) !== -1)) {
                    score = Math.max(score, 2);
                }
            }
            if (score > bestScore) {
                bestScore = score;
                best = w;
            }
        }
        return best;
    }

    function focusWindowByApp(desktopEntry, appName) {
        const win = findWindowForApp(desktopEntry, appName);
        if (!win) return false;
        Quickshell.execDetached(["niri", "msg", "action", "focus-window", "--id", String(win.id)]);
        return true;
    }

    function handleEvent(line) {
        if (!line || line.trim().length === 0) return;

        let event;
        try {
            event = JSON.parse(line);
        } catch (err) {
            console.warn("Niri event parse error:", err);
            return;
        }

        if (event.WorkspacesChanged) {
            root.workspaces = event.WorkspacesChanged.workspaces.slice().sort((a, b) => a.idx - b.idx);
            root.revision++;
        } else if (event.WorkspaceActivated) {
            const ev = event.WorkspaceActivated;
            const target = root.workspaces.find(w => w.id === ev.id);
            const targetOutput = target ? target.output : null;
            root.workspaces = root.workspaces.map(w => {
                const sameOutput = targetOutput !== null && w.output === targetOutput;
                return Object.assign({}, w, {
                    is_active: sameOutput ? (w.id === ev.id) : w.is_active,
                    is_focused: ev.focused ? (w.id === ev.id) : (sameOutput ? false : w.is_focused)
                });
            });
            root.revision++;
            root.workspaceSwitched();
        } else if (event.WorkspaceActiveWindowChanged) {
            const ev = event.WorkspaceActiveWindowChanged;
            root.workspaces = root.workspaces.map(w =>
                w.id === ev.workspace_id
                    ? Object.assign({}, w, { active_window_id: ev.active_window_id })
                    : w
            );
            root.revision++;
        } else if (event.WorkspaceUrgencyChanged) {
            const ev = event.WorkspaceUrgencyChanged;
            root.workspaces = root.workspaces.map(w =>
                w.id === ev.id
                    ? Object.assign({}, w, { is_urgent: !!ev.urgent })
                    : w
            );
            root.revision++;
        } else if (event.WindowsChanged) {
            const next = {};
            let focusedId = null;
            for (const w of event.WindowsChanged.windows) {
                next[w.id] = w;
                if (w.is_focused) focusedId = w.id;
            }
            root.windows = next;
            root.focusedWindowId = focusedId;
            root.revision++;
        } else if (event.WindowOpenedOrChanged) {
            const w = event.WindowOpenedOrChanged.window;
            const next = Object.assign({}, root.windows);
            if (w.is_focused) {
                for (const key in next) {
                    if (next[key].is_focused && next[key].id !== w.id) {
                        next[key] = Object.assign({}, next[key], { is_focused: false });
                    }
                }
                root.focusedWindowId = w.id;
            } else if (root.focusedWindowId === w.id) {
                root.focusedWindowId = null;
            }
            next[w.id] = w;
            root.windows = next;
            root.revision++;
        } else if (event.WindowFocusChanged) {
            const newId = event.WindowFocusChanged.id;
            const next = Object.assign({}, root.windows);
            for (const key in next) {
                const isFocused = (newId !== null && next[key].id === newId);
                if (next[key].is_focused !== isFocused) {
                    next[key] = Object.assign({}, next[key], { is_focused: isFocused });
                }
            }
            root.windows = next;
            root.focusedWindowId = newId;
            root.revision++;
        } else if (event.WindowClosed) {
            const closedId = event.WindowClosed.id;
            const next = Object.assign({}, root.windows);
            delete next[closedId];
            root.windows = next;
            if (root.focusedWindowId === closedId) {
                root.focusedWindowId = null;
            }
            root.revision++;
        } else if (event.OverviewOpenedOrClosed) {
            root.overviewOpen = !!event.OverviewOpenedOrClosed.is_open;
            root.revision++;
        }
    }

    Process {
        id: eventStream
        command: ["niri", "msg", "--json", "event-stream"]
        running: true

        stdout: SplitParser {
            onRead: data => root.handleEvent(data)
        }

        onExited: (code, status) => {
            console.warn("niri event-stream exited:", code, status);
            restartTimer.start();
        }
    }

    Timer {
        id: restartTimer
        interval: 2000
        repeat: false
        onTriggered: eventStream.running = true
    }
}
