import QtQuick
import QtQuick.Layouts
import qs.sdk

Rectangle {
    id: root

    property var popup: null
    property var entry: null
    readonly property var plugin: popup.plugin
    readonly property var main: plugin.main
    readonly property bool on: main.chosen.includes(entry.id)
    readonly property bool own: entry.url !== undefined
    readonly property var health: main.status[entry.id] || null

    radius: plugin.theme.borderRadius
    color: hover.hovered && on ? plugin.theme.surface1 : plugin.theme.surface0

    Behavior on color { ColorAnimation { duration: 150 } }

    HoverHandler {
        id: hover

        cursorShape: root.on ? Qt.PointingHandCursor : undefined
    }

    TapHandler {
        enabled: root.on
        onTapped: root.popup.show("source:" + root.entry.id)
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: root.plugin.s(12)
        anchors.rightMargin: root.plugin.s(12)
        layoutDirection: root.plugin.shell.layoutDirection
        spacing: root.plugin.s(12)

        SourceLogo {
            plugin: root.plugin
            source: root.entry.id
            size: root.plugin.s(34)
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: root.plugin.s(2)

            Words {
                Layout.fillWidth: true
                plugin: root.plugin
                text: root.entry.name
                font.weight: Font.DemiBold
            }

            Words {
                Layout.fillWidth: true
                plugin: root.plugin
                text: {
                    if (root.on && root.health && root.health.error !== "") return root.main.explain(root.health.error);
                    const from = root.own ? root.entry.url.split("/")[2] : root.main.countryName(root.entry.country);
                    return from + "  ·  " + (root.on && root.health ? root.main.storyCount(root.health.count) : root.popup.languageName(root.entry.lang));
                }
                color: root.on && root.health && root.health.error !== "" ? root.plugin.theme.peach : root.plugin.theme.subtext0
                font.pixelSize: root.plugin.s(11)
            }
        }

        PluginIconButton {
            visible: root.own
            icon: "󰩹"
            size: root.plugin.s(30)
            iconFontSize: root.plugin.s(15)
            accentColor: root.plugin.theme.surface1
            onClicked: root.main.removeFeed(root.entry.id)
        }

        PluginSwitch {
            checked: root.on
            onToggled: root.main.toggleSource(root.entry.id)
        }
    }
}
