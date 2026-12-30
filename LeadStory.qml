import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets

ClippingRectangle {
    id: root

    property var plugin: null
    property var story: null
    readonly property var main: plugin.main

    signal opened()

    radius: plugin.theme.borderRadius
    color: hover.hovered ? plugin.theme.surface1 : plugin.theme.surface0

    Behavior on color { ColorAnimation { duration: 150 } }

    HoverHandler {
        id: hover

        cursorShape: Qt.PointingHandCursor
    }

    TapHandler { onTapped: root.opened() }

    RowLayout {
        anchors.fill: parent
        layoutDirection: root.plugin.shell.layoutDirection
        spacing: 0

        Picture {
            id: picture

            Layout.fillHeight: true
            Layout.preferredWidth: Math.round(root.width * 0.5)
            visible: !failed
            plugin: root.plugin
            source: root.story.picture
            zoom: hover.hovered ? 1.03 : 1
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: root.plugin.s(20)
            spacing: root.plugin.s(10)

            Words {
                Layout.fillWidth: true
                plugin: root.plugin
                text: root.story.title
                wrapMode: Text.Wrap
                maximumLineCount: 4
                font.pixelSize: root.plugin.s(21)
                font.bold: true
                color: root.main && root.main.isRead(root.story) ? root.plugin.theme.subtext0 : root.plugin.theme.text
            }

            Words {
                Layout.fillWidth: true
                Layout.fillHeight: true
                plugin: root.plugin
                text: root.story.text
                wrapMode: Text.Wrap
                color: root.plugin.theme.subtext0
                font.pixelSize: root.plugin.s(13.5)
                lineHeight: 1.2
            }

            RowLayout {
                Layout.fillWidth: true
                layoutDirection: root.plugin.shell.layoutDirection
                spacing: root.plugin.s(8)

                Byline {
                    Layout.fillWidth: true
                    plugin: root.plugin
                    story: root.story
                }

                SaveButton {
                    plugin: root.plugin
                    story: root.story
                }
            }
        }
    }
}
