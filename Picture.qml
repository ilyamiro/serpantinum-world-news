import QtQuick
import Quickshell.Widgets
import qs.reusables

ClippingRectangle {
    id: root

    property var plugin: null
    property string source: ""
    property real zoom: 1
    readonly property bool failed: source === "" || image.status === Image.Error
    readonly property bool ready: image.status === Image.Ready

    color: plugin.theme.surface2

    BoundedImage {
        id: image

        anchors.fill: parent
        source: root.plugin.permissions.has("network") ? root.source : ""
        fillMode: Image.PreserveAspectCrop
        opacity: root.ready ? 1 : 0
        scale: root.zoom

        Behavior on opacity { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
    }
}
