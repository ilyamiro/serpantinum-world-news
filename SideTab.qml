import QtQuick
import QtQuick.Layouts
import qs.sdk

Item {
    id: root

    required property var popup
    required property string modelData
    required property int index
    readonly property var plugin: popup.plugin
    readonly property bool on: popup.page === modelData || modelData === "sources" && popup.page.startsWith("source:")
    readonly property color ink: on ? plugin.theme.mauve : (mouse.containsMouse ? plugin.theme.text : plugin.theme.subtext1)
    readonly property var icons: ({
        "top": "󰎕", "map": "󰍎", "world": "󰇧", "business": "󰄨", "technology": "󰍛", "science": "󰂓", "health": "󰋑",
        "sport": "󰒸", "culture": "󰏘", "saved": "󰃀", "sources": "󰒓"
    })
    property real press: mouse.pressed ? 0.95 : 1

    height: plugin.s(38)
    opacity: motion.shown
    scale: motion.size * press
    transform: Translate { x: (root.plugin.shell.rtl ? 1 : -1) * motion.shift }

    Behavior on press { Spring { fast: true } }

    onOnChanged: if (on) pop.restart()

    Motion {
        id: motion

        target: root
        order: root.index
        distance: root.plugin.s(22)
    }

    Connections {
        target: root.popup

        function onVisibleChanged() { if (root.popup.visible) motion.play(); }
    }

    Rectangle {
        anchors.fill: parent
        radius: root.plugin.theme.borderRadius
        color: root.plugin.theme.surface1
        opacity: mouse.containsMouse && !root.on ? 0.6 : 0

        Behavior on opacity { NumberAnimation { duration: 150 } }
    }

    Ripple {
        id: ripple

        ink: root.plugin.theme.mauve
        radius: root.plugin.theme.borderRadius
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: root.plugin.s(12)
        anchors.rightMargin: root.plugin.s(12)
        layoutDirection: root.plugin.shell.layoutDirection
        spacing: root.plugin.s(10)

        PluginIcon {
            id: icon

            Layout.preferredWidth: root.plugin.s(20)
            text: root.icons[root.modelData]
            font.pixelSize: root.plugin.s(17)
            color: root.ink

            Behavior on color { ColorAnimation { duration: 200 } }

            SequentialAnimation {
                id: pop

                PropertyAction { target: icon; property: "scale"; value: 0.6 }
                Spring { target: icon; property: "scale"; to: 1; fast: true; duration: 450 }
            }
        }

        Words {
            Layout.fillWidth: true
            plugin: root.plugin
            text: root.plugin.main ? root.plugin.main.sectionName(root.modelData) : ""
            font.weight: Font.Medium
            color: root.ink

            Behavior on color { ColorAnimation { duration: 200 } }
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: event => ripple.start(event.x, event.y)
        onClicked: root.popup.show(root.modelData)
    }
}
