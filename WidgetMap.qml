import QtQuick
import QtQuick.Layouts
import qs.sdk

NewsWidget {
    id: root

    readonly property real gap: Math.max(6, Math.min(16, Math.min(width, height) * 0.05))
    readonly property real size: Math.max(10, Math.min(18, Math.sqrt(width * height) * 0.033))
    readonly property var numbers: {
        const result = {};
        for (const story of stories) for (const code of story.places) result[code] = (result[code] || 0) + 1;
        return result;
    }
    readonly property var busiest: Object.keys(numbers).sort((a, b) => numbers[b] - numbers[a] || a.localeCompare(b))

    minWidth: 180
    minHeight: 90
    minAspect: 0.7
    maxAspect: 3.2

    onSectionChanged: map.look(section)

    PluginCard {
        anchors.fill: parent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: root.gap
            visible: root.stories.length > 0
            spacing: root.gap * 0.6

            WorldMap {
                id: map

                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                active: !root.editing && !root.previewMode
                plugin: root.plugin
                counts: root.numbers
                onChosen: code => {
                    root.main.place = "country:" + code;
                    root.openPopup();
                }
                onWidthChanged: look(root.section)
                onHeightChanged: look(root.section)
            }

            Repeater {
                model: root.height > 150 ? root.busiest.slice(0, Math.max(0, Math.floor((root.height - root.width / 2.36) / (root.size * 2)))) : []

                delegate: RowLayout {
                    id: row

                    required property string modelData

                    Layout.fillWidth: true
                    layoutDirection: root.plugin.shell.layoutDirection
                    spacing: root.size

                    Words {
                        Layout.preferredWidth: root.width * 0.34
                        plugin: root.plugin
                        text: root.main.countryName(row.modelData)
                        font.pixelSize: root.size
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: root.size * 0.5
                        radius: height / 2
                        color: root.plugin.theme.surface1

                        Rectangle {
                            anchors.right: root.plugin.shell.rtl ? parent.right : undefined
                            width: Math.max(height, parent.width * root.numbers[row.modelData] / root.numbers[root.busiest[0]])
                            height: parent.height
                            radius: height / 2
                            color: root.plugin.theme.mauve
                        }
                    }

                    Words {
                        plugin: root.plugin
                        text: root.numbers[row.modelData]
                        font.pixelSize: root.size
                        font.bold: true
                    }
                }
            }
        }

        WidgetRemark { widget: root }
    }
}
