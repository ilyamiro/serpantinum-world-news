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
    property bool opening: false
    readonly property var plugin: popup ? popup.plugin : null
    readonly property var main: plugin ? plugin.main : null
    property string filter: main ? main.language : "en"
    property string query: ""
    readonly property var languages: {
        if (!main) return [];
        const all = main.catalogue.map(one => one.lang).filter((lang, index, list) => list.indexOf(lang) === index && lang !== main.language);
        return [main.language, "all"].concat(all.sort((a, b) => popup.languageName(a).localeCompare(popup.languageName(b))));
    }
    readonly property var shown: {
        if (!main) return [];
        const others = main.catalogue.filter(one => !main.chosen.includes(one.id));
        const words = query.trim().toLowerCase();
        if (words !== "") return others.filter(one => (one.name + " " + main.countryName(one.country) + " " + popup.languageName(one.lang)).toLowerCase().includes(words));
        return filter === "all" ? others : others.filter(one => one.lang === filter);
    }

    spacing: plugin ? plugin.s(14) : 0

    RowLayout {
        Layout.fillWidth: true
        z: 2
        layoutDirection: root.plugin ? root.plugin.shell.layoutDirection : Qt.LeftToRight
        spacing: root.plugin ? root.plugin.s(8) : 0

        PluginDropdown {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            options: root.languages.map(code => code === "all" ? root.plugin.t("all_languages", "All languages") : root.popup.languageName(code))
            onValueChanged: index => {
                root.filter = root.languages[index];
                grid.positionViewAtBeginning();
            }
        }

        PluginInput {
            id: search

            Layout.fillWidth: true
            Layout.preferredWidth: 1
            leadingIcon: "󰍉"
            showClearButton: true
            placeholderText: root.plugin ? root.plugin.t("search_sources", "Search sources") : ""
            onTextEdited: text => root.query = text
            onCleared: root.query = ""
        }
    }

    GridView {
        id: grid

        readonly property real gap: root.plugin ? root.plugin.s(10) : 0

        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.rightMargin: -gap
        clip: true
        cellWidth: Math.floor(width / 3)
        cellHeight: root.plugin ? root.plugin.s(76) : 76
        layoutDirection: root.plugin ? root.plugin.shell.layoutDirection : Qt.LeftToRight
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel {
            objectProp: "id"
            values: root.shown
        }
        delegate: Item {
            id: cell

            required property var modelData

            width: grid.cellWidth
            height: grid.cellHeight

            PaperTile {
                x: root.plugin.shell.rtl ? grid.gap : 0
                width: parent.width - grid.gap
                height: parent.height - grid.gap
                popup: root.popup
                entry: cell.modelData
                mine: false
                onPressed: root.main.toggleSource(entry.id)
            }
        }
        ScrollBar.vertical: StyledScrollBar {
            rootObj: root.popup
            visible: grid.contentHeight > grid.height
        }
        displaced: Transition { NumberAnimation { properties: "x,y"; duration: 250; easing.type: Easing.OutCubic } }

        Notice {
            anchors.centerIn: parent
            visible: root.plugin !== null && root.shown.length === 0
            plugin: root.plugin
            text: root.plugin ? root.plugin.t("no_match", "No sources found") : ""
        }
    }
}
