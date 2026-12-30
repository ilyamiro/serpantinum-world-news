import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.sdk
import qs.reusables

Item {
    id: root

    property var popup: null
    property var spread: null
    property bool opening: false
    readonly property var plugin: popup ? popup.plugin : null
    readonly property var main: plugin ? plugin.main : null
    readonly property var story: spread ? spread.story : null
    readonly property var article: story ? (popup.articles[story.link] || null) : null
    readonly property var blocks: article && article.blocks ? article.blocks : []
    readonly property int side: story && popup.isMirrored(story) ? Text.AlignRight : Text.AlignLeft
    readonly property string remark: {
        if (!article || blocks.length > 0) return "";
        if (article.closed) return plugin.t("closed", "The full article is only on the site, it may need a subscription");
        if (article.error) return main.explain(article.error);
        return plugin.t("no_text", "The full article can only be read on the site");
    }

    RowLayout {
        id: tools

        anchors.left: parent.left
        anchors.right: parent.right
        layoutDirection: root.plugin.shell.layoutDirection
        spacing: root.plugin.s(8)

        Item { Layout.fillWidth: true }

        SaveButton {
            plugin: root.plugin
            story: root.story
        }

        PluginIconButton {
            id: copy

            property string copied: ""

            icon: root.story && copied === root.story.link ? "󰄬" : "󰌷"
            accentColor: root.plugin.theme.surface1
            onClicked: {
                if (!root.main.allowed) return;
                Quickshell.execDetached(["wl-copy", "--", root.story.link]);
                copied = root.story.link;
            }
        }

        PluginButton {
            icon: "󰏌"
            text: root.plugin.t("open_site", "Open in browser")
            onClicked: root.plugin.openUrl(root.story.link)
        }
    }

    Rectangle {
        anchors.fill: flick
        radius: Math.min(root.plugin.theme.borderRadius, root.plugin.s(16))
        color: root.plugin.theme.surface1
    }

    Flickable {
        id: flick

        anchors.fill: parent
        anchors.topMargin: tools.height + root.plugin.s(12)
        contentHeight: column.implicitHeight + root.plugin.s(36)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: StyledScrollBar {
            rootObj: root.popup
            visible: flick.contentHeight > flick.height
        }

        ColumnLayout {
            id: column

            x: root.plugin.s(18)
            y: root.plugin.s(18)
            width: parent.width - root.plugin.s(36)
            spacing: root.plugin.s(12)

            PluginText {
                Layout.fillWidth: true
                visible: root.blocks.length === 0 && text !== ""
                text: root.story ? root.story.text : ""
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                horizontalAlignment: root.side
                font.pixelSize: root.plugin.s(16)
                lineHeight: 1.35
            }

            Repeater {
                model: root.blocks

                delegate: PluginText {
                    required property var modelData
                    readonly property string kind: modelData.kind

                    Layout.fillWidth: true
                    Layout.topMargin: kind === "head" ? root.plugin.s(8) : 0
                    Layout.leftMargin: kind === "quote" || kind === "point" ? root.plugin.s(18) : 0
                    Layout.rightMargin: Layout.leftMargin
                    text: (kind === "point" ? "•  " : "") + modelData.text
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    horizontalAlignment: root.side
                    color: kind === "quote" ? root.plugin.theme.subtext0 : root.plugin.theme.text
                    font.pixelSize: root.plugin.s(kind === "head" ? 18 : 15)
                    font.weight: kind === "head" ? Font.Bold : Font.Normal
                    font.italic: kind === "quote"
                    lineHeight: kind === "head" ? 1.1 : 1.38
                }
            }

            LoaderIcon {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: root.plugin.s(20)
                implicitWidth: root.plugin.s(48)
                implicitHeight: root.plugin.s(48)
                visible: running
                running: root.story !== null && !root.article && root.popup.shown
                accentColor: root.plugin.theme.mauve
            }

            Words {
                Layout.fillWidth: true
                Layout.topMargin: root.plugin.s(6)
                visible: text !== ""
                plugin: root.plugin
                text: root.remark
                wrapMode: Text.Wrap
                color: root.plugin.theme.subtext0
            }

            PluginButton {
                Layout.alignment: root.plugin.shell.rtl ? Qt.AlignRight : Qt.AlignLeft
                visible: root.remark !== ""
                text: root.plugin.t("read_on_site", "Read on the site")
                accentColor: root.plugin.theme.mauve
                textColor: root.plugin.theme.base
                onClicked: root.plugin.openUrl(root.story.link)
            }
        }
    }
}
