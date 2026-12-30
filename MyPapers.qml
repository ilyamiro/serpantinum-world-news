import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.sdk
import qs.reusables

ColumnLayout {
    id: root

    property var popup: null
    property var spread: null
    property bool opening: true
    readonly property var plugin: popup ? popup.plugin : null
    readonly property var main: plugin ? plugin.main : null
    property var feeds: []
    property string problem: ""
    property var job: null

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
        if (!job) problem = main.notice;
    }

    function add(feed) {
        main.addFeed(feed);
        feeds = [];
        address.clear();
        address.text = "";
    }

    spacing: plugin ? plugin.s(12) : 0

    Component.onDestruction: if (job) job.stop()

    Connections {
        target: root.main

        function onAllowedChanged() {
            root.job = null;
            root.problem = "";
        }
    }

    PageHead {
        Layout.fillWidth: true
        visible: root.popup !== null
        popup: root.popup
        nameplate: true
        title: root.plugin.t("my_sources", "My sources")
        note: root.plugin.t("my_sources_hint", "Click one to read only its stories")
    }

    GridView {
        id: grid

        readonly property real gap: root.plugin.s(10)

        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.rightMargin: -gap
        clip: true
        cellWidth: Math.floor(width / 3)
        cellHeight: root.plugin.s(104)
        layoutDirection: root.plugin.shell.layoutDirection
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel {
            objectProp: "id"
            values: root.main ? root.main.chosen.map(id => root.main.byId[id]) : []
        }
        delegate: Item {
            id: cell

            required property var modelData

            width: grid.cellWidth
            height: grid.cellHeight

            PaperTile {
                width: parent.width - grid.gap
                height: parent.height - grid.gap
                popup: root.popup
                entry: cell.modelData
                onPressed: root.popup.visit("source:" + entry.id)
            }
        }
        ScrollBar.vertical: StyledScrollBar {
            rootObj: root.popup
            visible: grid.contentHeight > grid.height
        }
        add: Transition {
            NumberAnimation { property: "scale"; from: 0.7; to: 1; duration: 250; easing.type: Easing.OutCubic }
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 200 }
        }
        displaced: Transition {
            NumberAnimation { properties: "x,y"; duration: 250; easing.type: Easing.OutCubic }
            NumberAnimation { properties: "scale,opacity"; to: 1; duration: 150 }
        }

        Notice {
            anchors.centerIn: parent
            visible: root.main !== null && root.main.chosen.length === 0
            plugin: root.plugin
            text: root.plugin.t("no_sources", "Choose at least one source")
        }
    }

    Repeater {
        model: root.feeds

        delegate: RowLayout {
            id: found

            required property var modelData

            Layout.fillWidth: true
            layoutDirection: root.plugin.shell.layoutDirection
            spacing: root.plugin.s(12)

            Words {
                Layout.fillWidth: true
                plugin: root.plugin
                text: found.modelData.name
                font.weight: Font.DemiBold
            }

            PluginButton {
                text: root.plugin.t("add", "Add")
                onClicked: root.add(found.modelData)
            }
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

    RowLayout {
        Layout.fillWidth: true
        layoutDirection: root.plugin.shell.layoutDirection
        spacing: root.plugin.s(8)

        PluginInput {
            id: address

            Layout.fillWidth: true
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
            readonly property bool ready: address.text.trim() !== ""

            text: root.plugin.t("add", "Add")
            enabled: root.job === null
            accentColor: ready ? root.plugin.theme.mauve : root.plugin.theme.surface1
            textColor: ready ? root.plugin.theme.base : root.plugin.theme.subtext0
            onClicked: root.look()
        }
    }
}
