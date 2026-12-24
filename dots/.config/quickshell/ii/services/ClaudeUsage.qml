pragma Singleton

import qs.modules.common
import qs.modules.common.functions
import QtQuick
import Quickshell
import Quickshell.Io

/*
 * Claude plan limits (5-hour session and weekly), through scripts/ai/claude-usage.py.
 */
Singleton {
    id: root

    property bool installed: false
    property var windows: [] // [{ label, percent, severity, resetsAt }]
    property real fetchedAt: 0
    property string error: ""
    property real lastAttempt: 0
    property alias checking: usageProc.running

    readonly property string severity: windows.some(w => w.severity === "critical") ? "critical"
        : windows.some(w => w.severity !== "normal") ? "warning" : "normal"

    function refresh() {
        if (checking) return;
        lastAttempt = Date.now();
        usageProc.running = true;
    }
    // For hovering: no point in asking again right after an answer
    function refreshIfOld() {
        if (Date.now() - lastAttempt > 60 * 1000) refresh();
    }

    Timer {
        interval: 10 * 60 * 1000
        repeat: true
        triggeredOnStart: true
        running: Config.ready
        onTriggered: root.refresh()
    }

    Process {
        id: usageProc
        command: ["python3", FileUtils.trimFileProtocol(`${Directories.scriptPath}/ai/claude-usage.py`)]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    root.installed = data.installed;
                    root.windows = data.windows;
                    root.fetchedAt = data.fetchedAt;
                    root.error = data.error;
                } catch (e) {
                    root.windows = [];
                    root.error = "claude-usage.py failed";
                }
            }
        }
    }
}
