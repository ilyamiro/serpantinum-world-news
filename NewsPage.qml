import QtQuick
import Quickshell
import qs.sdk
import qs.reusables

Item {
    id: root

    property var popup: null
    property var spread: null
    property bool opening: true
    readonly property var plugin: popup ? popup.plugin : null
    readonly property var main: plugin ? plugin.main : null
    readonly property bool heading: opening && spread !== null && spread.number === 0
    readonly property var spreads: popup && spread ? popup.spreadsOf(spread.section, spread.query) : []
    readonly property var parts: spreads.length > 0 && blocked === "" ? spreads[Math.min(spread.number, spreads.length - 1)][opening ? 0 : 1] : []
    property var laid: []
    readonly property bool empty: spreads.length === 1 && spreads[0][0].length === 0
    readonly property string blocked: main && spread && (spread.section !== "saved" || !main.allowed) ? main.notice : ""
    readonly property bool waiting: empty && blocked === "" && main !== null && (main.loading || !main.started) && spread.section !== "saved" && spread.section !== "search"

    Binding {
        target: root
        property: "laid"
        value: root.parts
        when: root.popup !== null && !root.popup.turning
        restoreMode: Binding.RestoreNone
    }

    PageHead {
        id: head

        anchors.left: parent.left
        anchors.right: parent.right
        visible: root.popup !== null
        popup: root.popup
        opening: root.opening
        nameplate: root.heading
        title: !root.main || !root.spread ? "" : (root.spread.section === "top" && root.heading ? root.plugin.t("name", "World news") : root.popup.titleOf(root.spread))
        note: !root.main || !root.spread ? "" : root.popup.dateline(root.spread)
        number: root.spread && !root.empty ? String(root.spread.number * 2 + (root.opening ? 1 : 2)) : ""
    }

    Item {
        id: field

        anchors.fill: parent
        anchors.topMargin: head.height + root.plugin.s(root.heading ? 14 : 12)

        Repeater {
            model: ScriptModel {
                objectProp: "id"
                values: root.laid
            }

            delegate: Item {
                id: slot

                required property var modelData
                readonly property var cell: modelData.cell
                readonly property real gap: root.plugin.s(8)

                x: (root.plugin.shell.rtl ? 12 - cell[0] - cell[2] : cell[0]) / 12 * (field.width + gap)
                y: cell[1] / 12 * (field.height + gap)
                width: cell[2] / 12 * (field.width + gap) - gap
                height: cell[3] / 12 * (field.height + gap) - gap

                Piece {
                    anchors.fill: parent
                    plugin: root.plugin
                    story: slot.modelData.story
                    kind: slot.cell[4]
                    onOpened: root.popup.read(story)
                }
            }
        }

        PluginIcon {
            anchors.centerIn: parent
            visible: !root.opening && root.laid.length === 0
            text: root.spread ? root.popup.iconOf(root.spread.section) : ""
            font.pixelSize: root.plugin.s(120)
            color: root.plugin.theme.surface1
        }

        LoaderIcon {
            anchors.centerIn: parent
            width: root.plugin.s(64)
            height: root.plugin.s(64)
            visible: running
            running: root.opening && root.waiting && root.popup.shown
            accentColor: root.plugin.theme.mauve
        }

        Notice {
            anchors.centerIn: parent
            visible: root.opening && text !== ""
            plugin: root.plugin
            icon: ""
            text: {
                if (!root.main || !root.spread) return "";
                if (root.blocked !== "") return root.blocked;
                if (!root.empty || root.waiting) return "";
                if (root.spread.section === "search") return root.plugin.t("nothing_found", "Nothing found");
                if (root.spread.section === "saved") return root.plugin.t("nothing_saved", "Save a story to keep it here");
                if (root.spread.section.startsWith("country:")) return root.plugin.t("no_place_stories", "None of your sources writes about this place right now");
                return root.plugin.t("no_stories", "Your sources have nothing here right now");
            }
            button: !root.main || !root.main.allowed || root.main.missing || root.blocked === "" ? "" : (root.main.chosen.length === 0 ? root.plugin.t("sources", "Sources") : root.plugin.t("try_again", "Try again"))
            onPressed: {
                if (root.main.chosen.length === 0) root.popup.go("sources");
                else root.main.refresh();
            }
        }
    }
}
