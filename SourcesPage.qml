import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.sdk
import qs.reusables

ColumnLayout {
    id: root

    property var popup: null
    readonly property var plugin: popup.plugin
    readonly property var main: plugin.main
    readonly property var languages: {
        const all = main.catalogue.map(one => one.lang).filter((lang, index, list) => list.indexOf(lang) === index);
        const others = all.filter(lang => lang !== main.language).sort((a, b) => popup.languageName(a).localeCompare(popup.languageName(b)));
        return ["mine", "all", main.language].concat(others);
    }
    property string filter: "mine"
    property var first: []
    property var feeds: []
    property string problem: ""
    property var job: null

    readonly property var shown: {
        const words = popup.query.toLowerCase();
        const every = main.own.concat(main.catalogue);
        if (words !== "") return every.filter(one => (one.name + " " + main.countryName(one.country || "") + " " + popup.languageName(one.lang)).toLowerCase().includes(words));
        if (filter === "mine") return every.filter(one => first.includes(one.id) || main.chosen.includes(one.id));
        const list = filter === "all" ? every : every.filter(one => one.lang === filter);
        return list.filter(one => first.includes(one.id)).concat(list.filter(one => !first.includes(one.id)));
    }

    function look() {
        if (job || address.text.trim() === "") return;
        problem = "";
        feeds = [];
        job = main.find(address.text, reply => {
            job = null;
            if (reply.error) problem = main.explain(reply.error);
            else if (reply.feeds.length === 1) add(reply.feeds[0]);
            else feeds = reply.feeds;
        });
    }

    function add(feed) {
        main.addFeed(feed);
        feeds = [];
        address.clear();
        address.text = "";
        filter = "mine";
        languageChoice.currentIndex = 0;
        first = main.chosen;
    }

    spacing: plugin.s(12)

    Component.onCompleted: first = main.chosen
    Component.onDestruction: if (job) job.stop()

    Connections {
        target: root.main

        function onAllowedChanged() { root.job = null; }
    }

    RowLayout {
        Layout.fillWidth: true
        layoutDirection: root.plugin.shell.layoutDirection
        spacing: root.plugin.s(8)
        z: 2

        PluginDropdown {
            id: languageChoice

            implicitWidth: root.plugin.s(210)
            baseColor: root.plugin.theme.surface0
            options: root.languages.map(code => code === "mine" ? root.plugin.t("my_sources", "My sources") : (code === "all" ? root.plugin.t("all_languages", "All languages") : root.popup.languageName(code)))
            onValueChanged: index => {
                root.first = root.main.chosen;
                root.filter = root.languages[index];
                list.positionViewAtBeginning();
            }
        }

        PluginInput {
            id: address

            Layout.fillWidth: true
            baseColor: root.plugin.theme.surface0
            leadingIcon: "󰑫"
            showClearButton: true
            placeholderText: root.plugin.t("add_feed", "Add a website or RSS address")
            onTextEdited: {
                root.problem = "";
                root.feeds = [];
            }
            onCleared: {
                root.problem = "";
                root.feeds = [];
            }
            onAccepted: root.look()
        }

        PluginButton {
            text: root.plugin.t("add", "Add")
            enabled: root.job === null
            accentColor: address.text.trim() !== "" ? root.plugin.theme.mauve : root.plugin.theme.surface0
            textColor: address.text.trim() !== "" ? root.plugin.theme.base : root.plugin.theme.subtext0
            onClicked: root.look()
        }
    }

    Words {
        Layout.fillWidth: true
        visible: text !== ""
        plugin: root.plugin
        text: root.job ? root.plugin.t("looking", "Looking for feeds…") : root.problem
        color: root.job ? root.plugin.theme.subtext0 : root.plugin.theme.peach
        font.pixelSize: root.plugin.s(12)
    }

    Repeater {
        model: root.feeds

        delegate: PluginCard {
            id: found

            required property var modelData

            Layout.fillWidth: true
            implicitHeight: root.plugin.s(52)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: root.plugin.s(14)
                anchors.rightMargin: root.plugin.s(10)
                layoutDirection: root.plugin.shell.layoutDirection
                spacing: root.plugin.s(12)

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: root.plugin.s(2)

                    Words {
                        Layout.fillWidth: true
                        plugin: root.plugin
                        text: found.modelData.name
                        font.weight: Font.DemiBold
                    }

                    Words {
                        Layout.fillWidth: true
                        plugin: root.plugin
                        text: found.modelData.sample
                        color: root.plugin.theme.subtext0
                        font.pixelSize: root.plugin.s(11)
                    }
                }

                PluginButton {
                    text: root.plugin.t("add", "Add")
                    onClicked: root.add(found.modelData)
                }
            }
        }
    }

    GridView {
        id: list

        readonly property real gap: root.plugin.s(10)

        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.rightMargin: -gap
        Layout.bottomMargin: -root.plugin.s(16)
        bottomMargin: root.plugin.s(6)
        clip: true
        cellWidth: Math.floor(width / 2)
        cellHeight: root.plugin.s(58) + gap
        layoutDirection: root.plugin.shell.layoutDirection
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel {
            objectProp: "id"
            values: root.shown
        }
        delegate: Item {
            id: cell

            required property var modelData

            width: list.cellWidth
            height: list.cellHeight

            SourceCard {
                x: root.plugin.shell.rtl ? list.gap : 0
                width: parent.width - list.gap
                height: parent.height - list.gap
                popup: root.popup
                entry: cell.modelData
            }
        }
        ScrollBar.vertical: StyledScrollBar {
            rootObj: root.popup
            visible: list.contentHeight > list.height
        }

        Notice {
            anchors.centerIn: parent
            visible: root.shown.length === 0
            plugin: root.plugin
            text: root.popup.query !== "" ? root.plugin.t("no_match", "No sources found") : root.plugin.t("no_sources", "Choose at least one source")
        }
    }
}
