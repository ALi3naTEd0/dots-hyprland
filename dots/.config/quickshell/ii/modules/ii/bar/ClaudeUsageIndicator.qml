import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// Robot in the bar: hover to see the Claude limits, click to keep them open.
MouseArea {
    id: root
    property bool pinned: false

    function severityColor(severity, normalColor) {
        return severity === "critical" ? Appearance.colors.colError
            : severity === "normal" ? normalColor : Appearance.colors.colTertiary;
    }

    implicitWidth: icon.implicitWidth + 6 * 2
    implicitHeight: Appearance.sizes.barHeight
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor

    onEntered: ClaudeUsage.refreshIfOld()
    onClicked: {
        pinned = !pinned;
        ClaudeUsage.refreshIfOld();
    }

    MaterialSymbol {
        id: icon
        anchors.centerIn: parent
        text: "smart_toy"
        fill: root.containsMouse || root.pinned ? 1 : 0
        iconSize: Appearance.font.pixelSize.larger
        color: root.severityColor(ClaudeUsage.severity, Appearance.colors.colOnLayer0)
        opacity: ClaudeUsage.windows.length > 0 ? 1 : 0.5
    }

    ClaudeUsagePopup {
        hoverTarget: root
        active: root.containsMouse || root.pinned
        severityColor: root.severityColor
    }
}
