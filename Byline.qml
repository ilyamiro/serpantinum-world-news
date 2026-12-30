import QtQuick
import QtQuick.Layouts

RowLayout {
    id: root

    property var plugin: null
    property var story: null
    property real size: plugin.s(12)
    readonly property var main: plugin.main

    layoutDirection: plugin.shell.layoutDirection
    spacing: plugin.s(7)

    Item {
        implicitWidth: logos.width
        implicitHeight: logos.height

        Row {
            id: logos

            layoutDirection: root.plugin.shell.layoutDirection
            spacing: root.plugin.s(3)

            Repeater {
                model: root.story ? [root.story.source].concat(root.story.others.map(one => one.source)).slice(0, 4) : []

                delegate: SourceLogo {
                    required property string modelData

                    plugin: root.plugin
                    source: modelData
                    size: Math.round(root.size * 1.4)
                }
            }
        }
    }

    Words {
        id: said

        readonly property string brief: root.story && root.main ? root.main.byline(root.story) : ""
        readonly property string whole: root.story && root.story.count > 1 ? brief + "  ·  " + root.plugin.t("source_count", "{n} sources").replace("{n}", root.story.count) : brief

        Layout.fillWidth: true
        Layout.preferredWidth: measure.advanceWidth
        plugin: root.plugin
        text: measure.advanceWidth < width ? whole : (short.advanceWidth < width || !root.main || !root.story ? brief : root.main.age(root.story.time))
        color: root.plugin.theme.subtext0
        font.pixelSize: root.size

        TextMetrics {
            id: measure

            font: said.font
            text: said.whole
        }

        TextMetrics {
            id: short

            font: said.font
            text: said.brief
        }
    }
}
