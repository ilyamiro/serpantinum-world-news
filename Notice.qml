import QtQuick
import QtQuick.Layouts
import qs.sdk

ColumnLayout {
    id: root

    property var plugin: null
    property string icon: "󰎕"
    property string text: ""
    property string button: ""

    signal pressed()

    width: Math.min(parent.width - plugin.s(48), plugin.s(380))
    spacing: plugin.s(14)

    PluginIcon {
        Layout.alignment: Qt.AlignHCenter
        text: root.icon
        font.pixelSize: root.plugin.s(44)
        color: root.plugin.theme.surface2
    }

    Words {
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        text: root.text
        wrapMode: Text.Wrap
        color: root.plugin.theme.subtext0
        font.pixelSize: root.plugin.s(14)
    }

    PluginButton {
        Layout.alignment: Qt.AlignHCenter
        visible: root.button !== ""
        text: root.button
        accentColor: root.plugin.theme.mauve
        textColor: root.plugin.theme.base
        onClicked: root.pressed()
    }
}
