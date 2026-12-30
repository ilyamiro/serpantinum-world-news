import QtQuick
import QtQuick.Layouts

Item {
    id: root

    property var popup: null
    property real fold: 0
    readonly property var plugin: popup.plugin
    readonly property var main: plugin.main
    readonly property real margin: plugin.s(16)

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.fold
        height: parent.height
        color: root.plugin.theme.surface0
    }

    PageHead {
        id: head

        x: root.margin
        y: root.margin
        width: parent.width / 2 - root.margin * 2
        height: implicitHeight
        popup: root.popup
        nameplate: true
        title: root.plugin.t("map", "News map")
        note: root.plugin.t("map_hint", "Click a country to read about it")
    }

    WorldMap {
        id: map

        anchors.fill: parent
        anchors.margins: root.margin
        anchors.topMargin: head.y + head.height + root.plugin.s(8)
        anchors.bottomMargin: root.plugin.s(58)
        clip: true
        active: root.popup.shown
        plugin: root.plugin
        counts: root.main.counts()
        onChosen: code => root.popup.visit("country:" + code)
    }

    component Names: Row {
        id: names

        property var regions: []

        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.plugin.s(16)
        layoutDirection: root.plugin.shell.layoutDirection
        spacing: root.plugin.s(4)

        Repeater {
            model: names.regions

            delegate: Item {
                id: region

                required property string modelData

                width: Math.min(name.implicitWidth, root.width / 8 - root.plugin.s(24)) + root.plugin.s(24)
                height: name.implicitHeight + root.plugin.s(14)

                Rectangle {
                    anchors.fill: parent
                    radius: Math.min(root.plugin.theme.borderRadius, height / 2)
                    color: root.plugin.theme.surface1
                    opacity: over.hovered ? 1 : 0

                    Behavior on opacity { NumberAnimation { duration: 150 } }
                }

                Words {
                    id: name

                    anchors.centerIn: parent
                    width: Math.min(implicitWidth, parent.width - root.plugin.s(24))
                    text: root.main.sectionName(region.modelData)
                    font.pixelSize: root.plugin.s(14)
                    font.bold: true
                    color: over.hovered ? root.plugin.theme.mauve : root.plugin.theme.text
                }

                HoverHandler {
                    id: over

                    cursorShape: Qt.PointingHandCursor
                    onHoveredChanged: map.look(hovered ? region.modelData : "")
                }

                TapHandler { onTapped: root.popup.visit(region.modelData) }
            }
        }
    }

    Names {
        x: root.width / 4 - width / 2
        regions: root.plugin.shell.rtl ? root.main.regions.slice(4) : root.main.regions.slice(0, 4)
    }

    Names {
        x: root.width * 3 / 4 - width / 2
        regions: root.plugin.shell.rtl ? root.main.regions.slice(0, 4) : root.main.regions.slice(4)
    }
}
