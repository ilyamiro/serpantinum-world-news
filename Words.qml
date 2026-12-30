import QtQuick
import qs.sdk

PluginText {
    property var plugin: null

    textFormat: Text.PlainText
    elide: Text.ElideRight
    horizontalAlignment: plugin ? plugin.shell.textAlignment : Text.AlignLeft
}
