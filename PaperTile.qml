import QtQuick
import qs.sdk

Item {
    id: root

    property var popup: null
    property var entry: null
    property bool mine: true
    readonly property var plugin: popup.plugin
    readonly property var main: plugin.main
    readonly property var health: mine ? main.status[entry.id] || null : null
    readonly property bool ill: health !== null && health.error !== ""

    signal pressed()

    scale: tap.pressed ? 0.95 : 1

    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

    Rectangle {
        anchors.fill: parent
        radius: Math.min(root.plugin.theme.borderRadius, root.plugin.s(16))
        color: hover.hovered ? root.plugin.theme.surface2 : root.plugin.theme.surface1

        Behavior on color { ColorAnimation { duration: 150 } }
    }

    HoverHandler {
        id: hover

        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        id: tap

        onTapped: root.pressed()
    }

    SourceLogo {
        id: logo

        x: root.plugin.shell.rtl ? parent.width - width - root.plugin.s(12) : root.plugin.s(12)
        y: root.plugin.s(12)
        visible: root.mine
        plugin: root.plugin
        source: root.entry.id
        size: root.plugin.s(30)
    }

    PluginIconButton {
        x: root.plugin.shell.rtl ? root.plugin.s(8) : parent.width - width - root.plugin.s(8)
        y: root.plugin.s(8)
        visible: root.mine && hover.hovered
        icon: "󰅖"
        size: root.plugin.s(26)
        iconFontSize: root.plugin.s(14)
        accentColor: root.plugin.theme.surface0
        onClicked: root.entry.url !== undefined ? root.main.removeFeed(root.entry.id) : root.main.toggleSource(root.entry.id)
    }

    Column {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: root.plugin.s(12)
        anchors.bottomMargin: root.plugin.s(10)
        spacing: root.plugin.s(1)

        Words {
            width: parent.width
            plugin: root.plugin
            text: root.entry.name
            wrapMode: root.mine ? Text.NoWrap : Text.Wrap
            maximumLineCount: root.mine ? 1 : 2
            font.pixelSize: root.plugin.s(root.mine ? 13 : 14)
            fontSizeMode: root.mine ? Text.HorizontalFit : Text.FixedSize
            minimumPixelSize: root.plugin.s(10)
            font.weight: Font.Bold
        }

        Words {
            width: parent.width
            plugin: root.plugin
            text: root.ill ? root.main.explain(root.health.error) : (root.entry.url !== undefined ? root.entry.url.split("/")[2] : (root.health ? root.main.storyCount(root.health.count) : root.main.countryName(root.entry.country)))
            color: root.ill ? root.plugin.theme.peach : root.plugin.theme.subtext0
            font.pixelSize: root.plugin.s(11)
        }
    }
}
