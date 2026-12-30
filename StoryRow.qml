import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    property var plugin: null
    property var story: null
    property bool pictures: true
    property bool quiet: false
    property int lines: 2
    property real gap: plugin.s(8)
    property real size: plugin.s(13)
    readonly property var main: plugin.main
    readonly property bool seen: main !== null && main.isRead(story)

    signal opened()

    implicitHeight: Math.max(content.implicitHeight, picture.visible ? picture.height : 0) + gap * 2
    radius: Math.min(plugin.theme.borderRadius, height / 2)
    color: hover.hovered && !quiet ? plugin.theme.surface1 : Qt.alpha(plugin.theme.surface1, 0)

    Behavior on color { ColorAnimation { duration: 150 } }

    HoverHandler {
        id: hover

        cursorShape: root.quiet ? undefined : Qt.PointingHandCursor
    }

    TapHandler {
        enabled: !root.quiet
        onTapped: root.opened()
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: root.gap
        layoutDirection: root.plugin.shell.layoutDirection
        spacing: root.plugin.s(12)

        Picture {
            id: picture

            Layout.alignment: Qt.AlignVCenter
            implicitWidth: Math.round(root.size * 6)
            implicitHeight: Math.round(root.size * 3.7)
            visible: root.pictures && !failed
            plugin: root.plugin
            source: root.pictures ? root.story.picture : ""
            radius: Math.min(root.plugin.theme.borderRadius, root.plugin.s(10))
        }

        ColumnLayout {
            id: content

            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: root.plugin.s(4)

            Words {
                Layout.fillWidth: true
                plugin: root.plugin
                text: root.story.title
                wrapMode: Text.Wrap
                maximumLineCount: root.lines
                font.pixelSize: root.size
                font.weight: Font.DemiBold
                color: root.seen ? root.plugin.theme.subtext0 : root.plugin.theme.text
            }

            Byline {
                Layout.fillWidth: true
                plugin: root.plugin
                story: root.story
                size: Math.round(root.size * 0.85)
            }
        }
    }
}
