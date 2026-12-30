import QtQuick
import QtQuick.Layouts

Item {
    id: root

    property var plugin: null
    property var story: null
    property string kind: "brief"
    readonly property var main: plugin.main
    readonly property bool lead: kind === "lead" || kind === "banner"
    readonly property bool plain: kind === "brief" || kind === "banner"
    readonly property bool strip: kind === "strip"
    readonly property bool pictured: !plain && !picture.failed
    readonly property bool seen: main !== null && main.isRead(story)
    readonly property real size: plugin.s(lead ? (pictured ? 23 : 26) : (kind === "photo" ? (pictured ? 16 : 19) : (width > plugin.s(400) && !strip ? 18 : 14)))

    signal opened()

    Rectangle {
        anchors.fill: parent
        radius: Math.min(root.plugin.theme.borderRadius, root.plugin.s(16))
        color: hover.hovered ? root.plugin.theme.surface2 : root.plugin.theme.surface1

        Behavior on color { ColorAnimation { duration: 150 } }
    }

    HoverHandler {
        id: hover

        cursorShape: Qt.PointingHandCursor
    }

    TapHandler { onTapped: root.opened() }

    GridLayout {
        id: grid

        anchors.fill: parent
        anchors.margins: root.plugin.s(12)
        columns: root.strip ? 2 : 1
        columnSpacing: root.plugin.s(14)
        rowSpacing: root.plugin.s(10)
        layoutDirection: root.plugin.shell.layoutDirection

        Picture {
            id: picture

            Layout.fillWidth: !root.strip
            Layout.fillHeight: true
            Layout.preferredHeight: 0
            Layout.preferredWidth: root.strip ? grid.width * 0.34 : -1
            Layout.maximumHeight: root.strip ? grid.height : grid.height * (root.lead ? 0.58 : 0.52)
            Layout.minimumHeight: root.strip ? 0 : Layout.maximumHeight
            visible: root.pictured
            plugin: root.plugin
            radius: Math.min(root.plugin.theme.borderRadius, root.plugin.s(10))
            source: root.plain ? "" : root.story.picture
            zoom: hover.hovered ? 1.03 : 1

            SaveButton {
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: root.plugin.s(8)
                visible: hover.hovered || on
                plugin: root.plugin
                story: root.story
                size: root.plugin.s(28)
                iconFontSize: root.plugin.s(15)
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: root.plugin.s(5)

            Words {
                Layout.fillWidth: true
                plugin: root.plugin
                text: root.story.title
                wrapMode: Text.Wrap
                maximumLineCount: root.lead ? 3 : 4
                lineHeight: 1.05
                font.pixelSize: root.size
                font.weight: root.lead ? Font.Black : Font.Bold
                color: root.seen ? root.plugin.theme.subtext0 : root.plugin.theme.text
            }

            Byline {
                Layout.fillWidth: true
                plugin: root.plugin
                story: root.story
                size: root.plugin.s(11)
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: 0

                Words {
                    id: body

                    readonly property real letters: root.plugin.s(root.lead && !root.pictured ? 15 : 12)
                    readonly property int room: Math.floor(parent.height / (letters * 1.45))

                    width: parent.width
                    visible: room > 0
                    plugin: root.plugin
                    text: root.story.text
                    wrapMode: Text.Wrap
                    maximumLineCount: Math.max(1, room)
                    lineHeight: 1.1
                    color: root.plugin.theme.subtext0
                    font.pixelSize: letters
                }
            }
        }
    }
}
