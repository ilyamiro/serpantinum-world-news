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
    readonly property string place: popup.place
    readonly property var stories: main.list(place === "" ? "top" : place).filter(story => place !== "" || story.places.length > 0)

    spacing: plugin.s(12)

    onPlaceChanged: {
        list.positionViewAtBeginning();
        if (!place.startsWith("country:")) map.look(place);
    }
    Component.onCompleted: map.look(place)

    PluginCard {
        Layout.fillWidth: true
        implicitHeight: Math.round(width * 0.42)

        WorldMap {
            id: map

            anchors.fill: parent
            anchors.margins: root.plugin.s(8)
            clip: true
            plugin: root.plugin
            counts: root.main.counts()
            picked: root.place.startsWith("country:") ? root.place.slice(8) : ""
            onChosen: code => root.popup.place = picked === code ? "" : "country:" + code
        }
    }

    ListView {
        id: chips

        Layout.fillWidth: true
        implicitHeight: root.plugin.s(32)
        orientation: ListView.Horizontal
        layoutDirection: root.plugin.shell.layoutDirection
        spacing: root.plugin.s(6)
        clip: true
        model: [""].concat(root.main.regions)
        delegate: PluginButton {
            required property string modelData
            readonly property bool on: root.place === modelData

            height: chips.height
            text: modelData === "" ? root.plugin.t("whole_world", "Whole world") : root.main.sectionName(modelData)
            accentColor: on ? root.plugin.theme.mauve : root.plugin.theme.surface0
            textColor: on ? root.plugin.theme.base : root.plugin.theme.text
            onClicked: {
                root.popup.place = modelData;
                map.look(modelData);
            }
            onWheel: event => chips.flick((event.angleDelta.y || event.angleDelta.x) * 6, 0)
        }
    }

    GridView {
        id: list

        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.bottomMargin: -root.plugin.s(16)
        clip: true
        cellWidth: Math.floor(width / 2)
        cellHeight: root.plugin.s(76)
        layoutDirection: root.plugin.shell.layoutDirection
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel {
            objectProp: "id"
            values: root.stories
        }
        delegate: Item {
            id: cell

            required property var modelData

            width: list.cellWidth
            height: list.cellHeight

            StoryRow {
                anchors.fill: parent
                anchors.rightMargin: root.plugin.s(4)
                anchors.bottomMargin: root.plugin.s(4)
                plugin: root.plugin
                story: cell.modelData
                onOpened: root.popup.read(story)
            }
        }
        ScrollBar.vertical: StyledScrollBar {
            rootObj: root.popup
            visible: list.contentHeight > list.height
        }

        Notice {
            anchors.centerIn: parent
            visible: root.stories.length === 0 && !root.main.loading
            plugin: root.plugin
            icon: ""
            text: root.plugin.t("no_place_stories", "None of your sources writes about this place right now")
        }
    }
}
