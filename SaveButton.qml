import QtQuick
import qs.sdk

PluginIconButton {
    property var plugin: null
    property var story: null
    readonly property bool on: plugin.main !== null && plugin.main.isSaved(story)

    icon: on ? "󰃀" : "󰃃"
    accentColor: plugin.theme.surface1
    textColor: on ? plugin.theme.mauve : plugin.theme.text
    onClicked: plugin.main.toggleSaved(story)
}
