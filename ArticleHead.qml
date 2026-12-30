import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.sdk
import qs.reusables

Item {
    id: root

    property var popup: null
    property var spread: null
    property bool opening: true
    readonly property var plugin: popup ? popup.plugin : null
    readonly property var main: plugin ? plugin.main : null
    readonly property var story: spread ? spread.story : null
    readonly property var article: story ? (popup.articles[story.link] || null) : null
    readonly property bool mirrored: story !== null && popup.isMirrored(story)
    readonly property int side: mirrored ? Text.AlignRight : Text.AlignLeft

    PluginButton {
        id: back

        anchors.left: root.plugin.shell.rtl ? undefined : parent.left
        anchors.right: root.plugin.shell.rtl ? parent.right : undefined
        icon: root.plugin.shell.rtl ? "󰁔" : "󰁍"
        text: root.plugin.t("back", "Back")
        onClicked: root.popup.back()
    }

    Rectangle {
        anchors.fill: flick
        radius: Math.min(root.plugin.theme.borderRadius, root.plugin.s(16))
        color: root.plugin.theme.surface1
    }

    Flickable {
        id: flick

        anchors.fill: parent
        anchors.topMargin: back.height + root.plugin.s(12)
        contentHeight: column.implicitHeight + root.plugin.s(32)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: StyledScrollBar {
            rootObj: root.popup
            visible: flick.contentHeight > flick.height
        }

        ColumnLayout {
            id: column

            x: root.plugin.s(16)
            y: root.plugin.s(16)
            width: parent.width - root.plugin.s(32)
            spacing: root.plugin.s(14)

            PluginText {
                Layout.fillWidth: true
                text: root.story ? root.story.title : ""
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                horizontalAlignment: root.side
                font.pixelSize: root.plugin.s(28)
                font.weight: Font.Black
                lineHeight: 1.05
            }

            RowLayout {
                Layout.fillWidth: true
                layoutDirection: root.mirrored ? Qt.RightToLeft : Qt.LeftToRight
                spacing: root.plugin.s(10)

                SourceLogo {
                    plugin: root.plugin
                    source: root.story ? root.story.source : ""
                    size: root.plugin.s(32)
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: root.plugin.s(1)

                    Words {
                        Layout.fillWidth: true
                        horizontalAlignment: root.side
                        text: root.story ? root.main.sourceName(root.story.source) : ""
                        font.weight: Font.DemiBold
                    }

                    Words {
                        Layout.fillWidth: true
                        horizontalAlignment: root.side
                        text: root.story ? [root.article && root.article.author !== root.main.sourceName(root.story.source) ? root.article.author : "", root.main.age(root.story.time)].filter(part => part).join("  ·  ") : ""
                        color: root.plugin.theme.subtext0
                        font.pixelSize: root.plugin.s(12)
                    }
                }
            }

            Picture {
                Layout.fillWidth: true
                implicitHeight: Math.round(width * 0.58)
                visible: !failed
                plugin: root.plugin
                radius: Math.min(root.plugin.theme.borderRadius, root.plugin.s(14))
                source: root.story ? (root.story.picture || (root.article && root.article.picture) || "") : ""
            }

            Words {
                Layout.fillWidth: true
                Layout.topMargin: root.plugin.s(4)
                visible: root.story !== null && root.story.others.length > 0
                plugin: root.plugin
                text: root.plugin.t("also", "Also reported by")
                font.pixelSize: root.plugin.s(14)
                font.bold: true
            }

            Repeater {
                model: root.story ? root.story.others : []

                delegate: StoryRow {
                    required property var modelData

                    Layout.fillWidth: true
                    Layout.leftMargin: -gap
                    Layout.rightMargin: -gap
                    Layout.topMargin: -root.plugin.s(8)
                    plugin: root.plugin
                    story: Object.assign({ "others": [], "count": 1 }, modelData)
                    onOpened: root.popup.swap(modelData)
                }
            }
        }
    }
}
