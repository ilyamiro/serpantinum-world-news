import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.sdk
import qs.reusables

Item {
    id: root

    property var popup: null
    property var story: null
    property var article: null
    property var job: null
    readonly property var plugin: popup.plugin
    readonly property var main: plugin.main
    readonly property bool mirrored: story !== null && ["ar", "fa", "he"].includes(story.lang)
    readonly property int side: mirrored ? Text.AlignRight : Text.AlignLeft
    readonly property var blocks: article && article.blocks && article.blocks.length > 0 ? article.blocks : []
    readonly property string remark: {
        if (!article || blocks.length > 0) return "";
        if (article.closed) return plugin.t("closed", "The full article is only on the site, it may need a subscription");
        if (article.error) return main.explain(article.error);
        return plugin.t("no_text", "The full article can only be read on the site");
    }

    function load() {
        if (job) job.stop();
        article = null;
        job = null;
        body.contentY = 0;
        if (!story) return;
        const wanted = story.link;
        job = main.article(story, reply => {
            job = null;
            if (story && story.link === wanted) article = reply;
        });
        if (!job) article = { "error": "offline" };
    }

    onStoryChanged: load()
    Component.onDestruction: if (job) job.stop()

    Connections {
        target: root.main

        function onAllowedChanged() { if (!root.main.allowed) root.job = null; }
    }

    component Tool: PluginIconButton {
        size: root.plugin.s(34)
        accentColor: root.plugin.theme.surface0
    }

    component Passage: PluginText {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        horizontalAlignment: root.side
    }

    RowLayout {
        id: bar

        anchors.left: parent.left
        anchors.right: parent.right
        layoutDirection: root.plugin.shell.layoutDirection
        spacing: root.plugin.s(8)

        PluginButton {
            icon: root.plugin.shell.rtl ? "󰁔" : "󰁍"
            text: root.plugin.t("back", "Back")
            implicitHeight: root.plugin.s(34)
            accentColor: root.plugin.theme.surface0
            onClicked: root.popup.back()
        }

        Item { Layout.fillWidth: true }

        SaveButton {
            plugin: root.plugin
            story: root.story
            size: root.plugin.s(34)
            accentColor: root.plugin.theme.surface0
        }

        Tool {
            id: copy

            property bool copied: false

            icon: copied ? "󰄬" : "󰌷"
            textColor: copied ? root.plugin.theme.mauve : root.plugin.theme.text
            onClicked: {
                if (!root.main.allowed) return;
                Quickshell.execDetached(["wl-copy", "--", root.story.link]);
                copied = true;
            }

            Connections {
                target: root

                function onStoryChanged() { copy.copied = false; }
            }
        }

        PluginButton {
            icon: "󰏌"
            text: root.plugin.t("open_site", "Open in browser")
            implicitHeight: root.plugin.s(34)
            accentColor: root.plugin.theme.surface0
            onClicked: root.plugin.openUrl(root.story.link)
        }
    }

    Flickable {
        id: body

        anchors.fill: parent
        anchors.topMargin: bar.height + root.plugin.s(14)
        anchors.bottomMargin: -root.plugin.s(16)
        contentHeight: column.implicitHeight + root.plugin.s(40)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: StyledScrollBar {
            rootObj: root.popup
            visible: body.contentHeight > body.height
        }

        ColumnLayout {
            id: column

            width: Math.min(parent.width - root.plugin.s(24), root.plugin.s(660))
            x: (parent.width - width) / 2
            spacing: root.plugin.s(14)

            Picture {
                Layout.fillWidth: true
                implicitHeight: Math.round(width * 0.52)
                visible: !failed
                plugin: root.plugin
                radius: root.plugin.theme.borderRadius
                source: root.story ? (root.story.picture || (root.article && root.article.picture) || "") : ""
            }

            Passage {
                text: root.story ? root.story.title : ""
                font.pixelSize: root.plugin.s(25)
                font.bold: true
                lineHeight: 1.1
            }

            RowLayout {
                Layout.fillWidth: true
                layoutDirection: root.mirrored ? Qt.RightToLeft : Qt.LeftToRight
                spacing: root.plugin.s(10)

                SourceLogo {
                    plugin: root.plugin
                    source: root.story ? root.story.source : ""
                    size: root.plugin.s(30)
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: root.plugin.s(1)

                    Passage {
                        text: root.story ? root.main.sourceName(root.story.source) : ""
                        font.weight: Font.DemiBold
                    }

                    Passage {
                        text: root.story ? [root.article && root.article.author !== root.main.sourceName(root.story.source) ? root.article.author : "", root.main.age(root.story.time)].filter(part => part).join("  ·  ") : ""
                        color: root.plugin.theme.subtext0
                        font.pixelSize: root.plugin.s(12)
                        elide: Text.ElideRight
                        wrapMode: Text.NoWrap
                    }
                }
            }

            Passage {
                visible: root.blocks.length === 0 && text !== ""
                text: root.story ? root.story.text : ""
                font.pixelSize: root.plugin.s(16)
                lineHeight: 1.35
            }

            Repeater {
                model: root.blocks

                delegate: Passage {
                    required property var modelData
                    readonly property string kind: modelData.kind

                    Layout.topMargin: kind === "head" ? root.plugin.s(8) : 0
                    Layout.leftMargin: kind === "quote" || kind === "point" ? root.plugin.s(20) : 0
                    Layout.rightMargin: kind === "quote" ? root.plugin.s(20) : 0
                    text: (kind === "point" ? "•  " : "") + modelData.text
                    color: kind === "quote" ? root.plugin.theme.subtext0 : root.plugin.theme.text
                    font.pixelSize: root.plugin.s(kind === "head" ? 18 : 15)
                    font.weight: kind === "head" ? Font.Bold : Font.Normal
                    font.italic: kind === "quote"
                    lineHeight: kind === "head" ? 1.1 : 1.4
                }
            }

            LoaderIcon {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: root.plugin.s(20)
                implicitWidth: root.plugin.s(48)
                implicitHeight: root.plugin.s(48)
                visible: running
                running: root.job !== null && root.popup.shown
                accentColor: root.plugin.theme.mauve
            }

            PluginCard {
                Layout.fillWidth: true
                implicitHeight: more.implicitHeight + root.plugin.s(28)
                visible: root.remark !== ""

                RowLayout {
                    id: more

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: root.plugin.s(16)
                    layoutDirection: root.plugin.shell.layoutDirection
                    spacing: root.plugin.s(14)

                    Words {
                        Layout.fillWidth: true
                        plugin: root.plugin
                        text: root.remark
                        wrapMode: Text.Wrap
                        color: root.plugin.theme.subtext0
                    }

                    PluginButton {
                        text: root.plugin.t("read_on_site", "Read on the site")
                        accentColor: root.plugin.theme.mauve
                        textColor: root.plugin.theme.base
                        onClicked: root.plugin.openUrl(root.story.link)
                    }
                }
            }

            Words {
                Layout.fillWidth: true
                Layout.topMargin: root.plugin.s(10)
                visible: root.story !== null && root.story.others.length > 0
                plugin: root.plugin
                text: root.plugin.t("also", "Also reported by")
                font.pixelSize: root.plugin.s(15)
                font.bold: true
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: root.plugin.s(8)

                Repeater {
                    model: root.story ? root.story.others : []

                    delegate: PluginCard {
                        id: other

                        required property var modelData

                        Layout.fillWidth: true
                        implicitHeight: row.implicitHeight

                        StoryRow {
                            id: row

                            anchors.left: parent.left
                            anchors.right: parent.right
                            plugin: root.plugin
                            story: Object.assign({ "others": [], "count": 1 }, other.modelData)
                            gap: root.plugin.s(10)
                            onOpened: root.popup.swap(other.modelData)
                        }
                    }
                }
            }
        }
    }
}
