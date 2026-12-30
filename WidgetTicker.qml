import QtQuick
import QtQuick.Layouts
import qs.sdk

Turning {
    id: root

    readonly property bool flat: height < 90
    readonly property real gap: Math.max(8, Math.min(24, height * 0.14))
    readonly property real size: flat ? Math.max(11, Math.min(24, height * 0.34)) : Math.max(13, Math.min(44, Math.sqrt(width * height) * 0.075))
    property var shownStory: null

    minWidth: 180
    minHeight: 34
    minAspect: 0.7
    maxAspect: 40
    turns: 15
    resting: hover.hovered

    onCurrentChanged: {
        if (!shownStory || !current || shownStory.id === current.id) shownStory = current;
        else swap.restart();
    }
    Component.onCompleted: shownStory = current

    PluginCard {
        anchors.fill: parent
        clip: true

        HoverHandler {
            id: hover

            cursorShape: root.editing || !root.current ? undefined : Qt.PointingHandCursor
        }

        TapHandler { onTapped: if (root.shownStory) root.open(root.shownStory) }

        WheelHandler {
            enabled: !root.editing && !root.previewMode
            onWheel: event => root.turn(event.angleDelta.y > 0 ? -1 : 1)
        }

        GridLayout {
            id: line

            property real slide: 0

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: root.flat ? Math.max(root.gap, root.plugin.s(12)) : root.gap
            anchors.rightMargin: anchors.leftMargin
            visible: root.shownStory !== null
            columns: root.flat ? 3 : 1
            columnSpacing: root.plugin.s(10)
            rowSpacing: root.gap * 0.6
            layoutDirection: root.plugin.shell.layoutDirection
            transform: Translate { y: line.slide }

            SourceLogo {
                visible: root.flat
                plugin: root.plugin
                source: root.shownStory ? root.shownStory.source : ""
                size: root.size * 1.4
            }

            Words {
                Layout.fillWidth: true
                plugin: root.plugin
                text: root.shownStory ? root.shownStory.title : ""
                wrapMode: root.flat ? Text.NoWrap : Text.Wrap
                maximumLineCount: root.flat ? 1 : Math.max(1, Math.floor((root.height - root.gap * 3 - root.size) / (root.size * 1.3)))
                font.pixelSize: root.size
                font.weight: root.flat ? Font.DemiBold : Font.Bold
            }

            Words {
                visible: root.flat && root.width > 420
                plugin: root.plugin
                text: root.shownStory && root.main ? root.main.age(root.shownStory.time) : ""
                color: root.plugin.theme.subtext0
                font.pixelSize: root.size * 0.8
            }

            Byline {
                Layout.fillWidth: true
                visible: !root.flat
                plugin: root.plugin
                story: root.shownStory
                size: Math.max(11, Math.min(18, Math.round(root.size * 0.5)))
            }
        }

        SequentialAnimation {
            id: swap

            ParallelAnimation {
                NumberAnimation { target: line; property: "opacity"; to: 0; duration: 160; easing.type: Easing.InCubic }
                NumberAnimation { target: line; property: "slide"; to: -root.size * 0.7; duration: 160; easing.type: Easing.InCubic }
            }
            ScriptAction {
                script: {
                    root.shownStory = root.current;
                    line.slide = root.size * 0.7;
                }
            }
            ParallelAnimation {
                NumberAnimation { target: line; property: "opacity"; to: 1; duration: 260; easing.type: Easing.OutCubic }
                NumberAnimation { target: line; property: "slide"; to: 0; duration: 320; easing.type: Easing.OutCubic }
            }
        }

        WidgetRemark { widget: root }
    }
}
