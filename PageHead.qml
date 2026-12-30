import QtQuick
import QtQuick.Layouts

Item {
    id: root

    property var popup: null
    property bool opening: true
    property bool nameplate: false
    property string title: ""
    property string note: ""
    property string number: ""
    readonly property var plugin: popup.plugin

    implicitHeight: nameplate ? plugin.s(64) : plugin.s(20)

    ColumnLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        visible: root.nameplate
        spacing: 0

        Words {
            Layout.fillWidth: true
            plugin: root.plugin
            text: root.title
            font.pixelSize: root.plugin.s(34)
            font.weight: Font.Black
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: root.plugin.s(20)
        }

        Words {
            Layout.fillWidth: true
            plugin: root.plugin
            text: root.note
            color: root.plugin.theme.subtext0
            font.pixelSize: root.plugin.s(12)
        }
    }

    RowLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        visible: !root.nameplate
        layoutDirection: root.opening === root.plugin.shell.rtl ? Qt.RightToLeft : Qt.LeftToRight
        spacing: root.plugin.s(10)

        Words {
            text: root.number
            visible: text !== ""
            font.pixelSize: root.plugin.s(13)
            font.bold: true
            color: root.plugin.theme.mauve
        }

        Words {
            Layout.fillWidth: true
            horizontalAlignment: root.opening === root.plugin.shell.rtl ? Text.AlignRight : Text.AlignLeft
            text: root.title
            font.pixelSize: root.plugin.s(12)
            color: root.plugin.theme.subtext0
        }
    }
}
