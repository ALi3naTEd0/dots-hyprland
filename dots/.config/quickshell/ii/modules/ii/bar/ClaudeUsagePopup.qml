pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

StyledPopup {
    id: root
    required property var severityColor

    ColumnLayout {
        id: content
        property real now: Date.now()
        anchors.centerIn: parent
        spacing: 10

        function duration(ms) {
            const minutes = Math.max(0, Math.round(ms / 60000));
            const d = Math.floor(minutes / 1440), h = Math.floor(minutes % 1440 / 60), m = minutes % 60;
            return d > 0 ? `${d}d ${h}h` : h > 0 ? `${h}h ${m}m` : `${m}m`;
        }

        Timer {
            interval: 15000
            repeat: true
            triggeredOnStart: true
            running: root.active
            onTriggered: content.now = Date.now()
        }

        StyledPopupHeaderRow {
            icon: "smart_toy"
            label: Translation.tr("Claude usage")
        }

        Repeater {
            model: ClaudeUsage.windows

            ColumnLayout {
                id: entry
                required property var modelData
                readonly property date resets: new Date(modelData.resetsAt)
                Layout.fillWidth: true
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    StyledText {
                        Layout.fillWidth: true
                        text: entry.modelData.label
                        color: Appearance.colors.colOnSurfaceVariant
                    }
                    StyledText {
                        text: `${Math.round(entry.modelData.percent)}%`
                        font.weight: Font.DemiBold
                        color: root.severityColor(entry.modelData.severity, Appearance.colors.colOnSurfaceVariant)
                    }
                }
                StyledProgressBar {
                    Layout.fillWidth: true
                    valueBarWidth: 230
                    value: Math.min(1, entry.modelData.percent / 100)
                    highlightColor: root.severityColor(entry.modelData.severity, Appearance.colors.colPrimary)
                }
                StyledText {
                    visible: entry.modelData.resetsAt !== ""
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    color: Appearance.colors.colSubtext
                    text: Translation.tr("Resets in %1 (%2)").arg(content.duration(entry.resets.getTime() - content.now)).arg(Qt.locale().toString(entry.resets, `ddd ${Config.options.time.format}`))
                }
            }
        }

        StyledText {
            Layout.maximumWidth: 230
            wrapMode: Text.Wrap
            font.pixelSize: Appearance.font.pixelSize.smaller
            color: Appearance.colors.colSubtext
            text: ClaudeUsage.error !== "" ? ClaudeUsage.error
                : ClaudeUsage.fetchedAt === 0 ? Translation.tr("Checking...")
                : content.now - ClaudeUsage.fetchedAt < 60000 ? Translation.tr("Updated just now")
                : Translation.tr("Updated %1 ago").arg(content.duration(content.now - ClaudeUsage.fetchedAt))
        }
    }
}
