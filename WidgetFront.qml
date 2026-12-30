import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.sdk

NewsWidget {
    id: root

    property bool pictures: true
    readonly property bool wide: width > height * 1.75
    readonly property real gap: Math.max(8, Math.min(16, Math.min(width, height) * 0.045))
    readonly property real size: Math.max(10, Math.min(20, Math.sqrt(width * height) * 0.034))
    readonly property var lead: stories.slice(0, 5).find(story => pictures && story.picture !== "") || stories[0] || null
    readonly property var rest: lead ? stories.filter(story => story.id !== lead.id) : []

    minWidth: 220
    minHeight: 160
    minAspect: 0.5
    maxAspect: 4

    PluginCard {
        anchors.fill: parent

        GridLayout {
            anchors.fill: parent
            anchors.margins: root.gap
            visible: root.lead !== null
            columns: root.wide ? 2 : 1
            columnSpacing: root.gap
            rowSpacing: root.gap
            layoutDirection: root.plugin.shell.layoutDirection

            Item {
                id: top

                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                Layout.preferredHeight: root.wide ? 1 : 1.7

                TapHandler { onTapped: root.open(root.lead) }

                HoverHandler { cursorShape: root.editing ? undefined : Qt.PointingHandCursor }

                ColumnLayout {
                    anchors.fill: parent
                    spacing: root.gap * 0.6

                    Picture {
                        id: picture

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.minimumHeight: 0
                        visible: root.pictures && !failed
                        plugin: root.plugin
                        radius: root.plugin.theme.borderRadius * 0.8
                        source: root.pictures && root.lead ? root.lead.picture : ""
                    }

                    Words {
                        Layout.fillWidth: true
                        plugin: root.plugin
                        text: root.lead ? root.lead.title : ""
                        wrapMode: Text.Wrap
                        maximumLineCount: 3
                        font.pixelSize: root.size * 1.25
                        font.bold: true
                    }

                    Words {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        visible: !picture.visible
                        plugin: root.plugin
                        text: root.lead ? root.lead.text : ""
                        wrapMode: Text.Wrap
                        color: root.plugin.theme.subtext0
                        font.pixelSize: root.size
                    }

                    Byline {
                        Layout.fillWidth: true
                        plugin: root.plugin
                        story: root.lead
                        size: Math.round(root.size * 0.85)
                    }
                }
            }

            Item {
                id: below

                readonly property real step: root.size * 4.4

                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                Layout.preferredHeight: 1
                visible: root.height > 200 || root.wide

                Column {
                    anchors.fill: parent

                    Repeater {
                        model: root.rest.slice(0, Math.max(1, Math.floor(below.height / below.step)))

                        delegate: Item {
                            id: slot

                            required property var modelData

                            width: below.width
                            height: below.height / Math.max(1, Math.floor(below.height / below.step))

                            StoryRow {
                                anchors.fill: parent
                                plugin: root.plugin
                                story: slot.modelData
                                pictures: root.pictures && root.width > 300
                                quiet: root.editing
                                gap: root.size * 0.35
                                size: root.size
                                onOpened: root.open(slot.modelData)
                            }
                        }
                    }
                }
            }
        }

        WidgetRemark { widget: root }
    }
}
