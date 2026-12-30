import QtQuick
import Quickshell.Widgets
import qs.reusables

ClippingRectangle {
    id: root

    property var plugin: null
    property string source: ""
    property real size: 0
    readonly property var main: plugin.main
    readonly property string file: main ? (main.logos[source] || "") : ""

    implicitWidth: size
    implicitHeight: size
    radius: Math.min(plugin.theme.borderRadius, size * 0.28)
    color: picture.status === Image.Ready ? "white" : plugin.theme.surface2

    Words {
        anchors.centerIn: parent
        visible: picture.status !== Image.Ready
        text: root.main ? root.main.sourceName(root.source).replace(/^(the|le|la|il|el|der|die|das)\s+/i, "").charAt(0).toUpperCase() : ""
        font.pixelSize: root.size * 0.55
        font.bold: true
        color: root.plugin.theme.subtext1
    }

    BoundedImage {
        id: picture

        anchors.fill: parent
        source: root.file
        visible: status === Image.Ready
        fillMode: Image.PreserveAspectFit
    }
}
