import QtQuick
import QtQuick.Controls
import Quickshell
import qs.reusables

Item {
    id: root

    property var popup: null
    property var stories: []
    readonly property var plugin: popup.plugin
    readonly property bool leading: popup.query === "" && popup.page !== "saved" && stories.length > 3
    readonly property var lead: leading ? (stories.slice(0, 6).find(story => story.picture !== "") || stories[0]) : null
    readonly property var rest: lead ? stories.filter(story => story.id !== lead.id) : stories

    function toTop() {
        grid.positionViewAtBeginning();
    }

    GridView {
        id: grid

        readonly property real gap: root.plugin.s(12)
        readonly property int columns: 3

        anchors.fill: parent
        anchors.rightMargin: -gap
        anchors.bottomMargin: -root.plugin.s(16)
        bottomMargin: root.plugin.s(4)
        clip: true
        cellWidth: Math.floor(width / columns)
        cellHeight: root.plugin.s(250)
        layoutDirection: root.plugin.shell.layoutDirection
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: cellHeight
        model: ScriptModel {
            objectProp: "id"
            values: root.rest
        }
        header: Item {
            width: grid.width
            height: root.lead ? root.plugin.s(262) + grid.gap : 0

            Loader {
                width: parent.width - grid.gap
                height: parent.height - grid.gap
                active: root.lead !== null
                sourceComponent: LeadStory {
                    plugin: root.plugin
                    story: root.lead
                    onOpened: root.popup.read(story)
                }
            }
        }
        delegate: Item {
            id: cell

            required property var modelData

            width: grid.cellWidth
            height: grid.cellHeight

            StoryCard {
                x: root.plugin.shell.rtl ? grid.gap : 0
                width: parent.width - grid.gap
                height: parent.height - grid.gap
                plugin: root.plugin
                story: cell.modelData
                onOpened: root.popup.read(story)
            }
        }
        ScrollBar.vertical: StyledScrollBar {
            rootObj: root.popup
            visible: grid.contentHeight > grid.height
        }
    }
}
