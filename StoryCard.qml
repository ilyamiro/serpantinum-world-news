import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets

ClippingRectangle {
    id: root

    property var plugin: null
    property var story: null
    readonly property var main: plugin.main
    readonly property bool pictured: !picture.failed
    readonly property bool seen: main !== null && main.isRead(story)
    property real press: tap.pressed ? 0.975 : 1

    signal opened()

    radius: plugin.theme.borderRadius
    color: hover.hovered ? plugin.theme.surface1 : plugin.theme.surface0
    scale: press

    Behavior on color { ColorAnimation { duration: 150 } }
    Behavior on press { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

    HoverHandler {
        id: hover

        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        id: tap

        onTapped: root.opened()
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        Picture {
            id: picture

            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(root.height * 0.5)
            visible: root.pictured
            plugin: root.plugin
            source: root.story.picture
            zoom: hover.hovered ? 1.04 : 1
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: root.plugin.s(12)
            spacing: root.plugin.s(6)

            Words {
                Layout.fillWidth: true
                plugin: root.plugin
                text: root.story.title
                wrapMode: Text.Wrap
                maximumLineCount: root.pictured ? 3 : 5
                font.pixelSize: root.plugin.s(root.pictured ? 13.5 : 15)
                font.weight: Font.DemiBold
                color: root.seen ? root.plugin.theme.subtext0 : root.plugin.theme.text
            }

            Words {
                Layout.fillWidth: true
                Layout.fillHeight: true
                plugin: root.plugin
                text: root.pictured ? "" : root.story.text
                wrapMode: Text.Wrap
                color: root.plugin.theme.subtext0
                font.pixelSize: root.plugin.s(12.5)
                lineHeight: 1.15
            }

            Byline {
                Layout.fillWidth: true
                plugin: root.plugin
                story: root.story
                size: root.plugin.s(11)
            }
        }
    }

    SaveButton {
        anchors.top: parent.top
        anchors.right: root.plugin.shell.rtl ? undefined : parent.right
        anchors.left: root.plugin.shell.rtl ? parent.left : undefined
        anchors.margins: root.plugin.s(8)
        visible: root.pictured && (hover.hovered || on)
        plugin: root.plugin
        story: root.story
        size: root.plugin.s(28)
        iconFontSize: root.plugin.s(15)
    }
}
