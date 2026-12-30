import QtQuick
import QtQuick.Layouts
import qs.sdk

NewsWidget {
    id: root

    property bool pictures: true
    readonly property real gap: Math.max(8, Math.min(16, Math.min(width, height) * 0.05))
    readonly property real size: Math.max(10, Math.min(18, width * 0.034))
    readonly property int rows: Math.max(1, Math.floor((area.height + 1) / (size * 4.4)))

    minWidth: 180
    minHeight: 80
    minAspect: 0.35
    maxAspect: 5

    PluginCard {
        anchors.fill: parent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: root.gap
            visible: root.stories.length > 0
            spacing: root.gap * 0.5

            Words {
                Layout.fillWidth: true
                Layout.leftMargin: root.size * 0.35
                Layout.rightMargin: root.size * 0.35
                visible: root.height > root.size * 11
                plugin: root.plugin
                text: root.main ? root.main.sectionName(root.section) : ""
                font.pixelSize: root.size * 1.2
                font.bold: true

                TapHandler { onTapped: root.openPopup() }
            }

            Item {
                id: area

                Layout.fillWidth: true
                Layout.fillHeight: true

                Column {
                    anchors.fill: parent

                    Repeater {
                        model: root.stories.slice(0, root.rows)

                        delegate: Item {
                            id: slot

                            required property var modelData

                            width: area.width
                            height: area.height / root.rows

                            StoryRow {
                                anchors.fill: parent
                                plugin: root.plugin
                                story: slot.modelData
                                pictures: root.pictures && root.width > 260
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
