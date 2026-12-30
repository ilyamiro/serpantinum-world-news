import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.sdk

Turning {
    id: root

    readonly property real gap: Math.max(8, Math.min(20, Math.min(width, height) * 0.055))
    readonly property real size: Math.max(11, Math.min(26, Math.sqrt(width * height) * 0.045))
    property var shownStory: current
    property bool second: false

    minWidth: 160
    minHeight: 110
    minAspect: 0.5
    maxAspect: 4
    resting: hover.hovered

    onCurrentChanged: {
        if (!current || shownStory && shownStory.id === current.id) {
            shownStory = current;
            return;
        }
        shownStory = current;
        fresh.restart();
    }
    Component.onCompleted: shownStory = current

    ClippingRectangle {
        anchors.fill: parent
        radius: root.plugin.theme.borderRadius
        color: root.plugin.theme.surface0

        HoverHandler {
            id: hover

            cursorShape: root.editing || !root.current ? undefined : Qt.PointingHandCursor
        }

        TapHandler { onTapped: if (root.current) root.open(root.current) }

        WheelHandler {
            enabled: !root.editing && !root.previewMode
            onWheel: event => root.turn(event.angleDelta.y > 0 ? -1 : 1)
        }

        Item {
            id: art

            anchors.fill: parent

            Repeater {
                model: root.deck

                delegate: Picture {
                    required property var modelData
                    required property int index
                    readonly property bool front: root.shownStory !== null && modelData.id === root.shownStory.id
                    readonly property bool soon: index === (root.index + 1) % Math.max(1, root.deck.length)

                    anchors.fill: parent
                    plugin: root.plugin
                    source: front || soon || opacity > 0 ? modelData.picture : ""
                    opacity: front && !failed ? 1 : 0
                    visible: opacity > 0 || soon

                    Behavior on opacity { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
                }
            }
        }

        Rectangle {
            id: panel

            readonly property bool pictured: root.shownStory !== null && root.shownStory.picture !== ""

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: pictured ? root.gap * 0.7 : 0
            visible: root.shownStory !== null
            height: pictured ? Math.min(words.implicitHeight + root.gap * 1.4, parent.height - root.gap) : parent.height
            radius: Math.max(0, root.plugin.theme.borderRadius - (pictured ? root.gap * 0.4 : 0))
            color: root.plugin.theme.surface0

            Behavior on height { NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }

            ColumnLayout {
                id: words

                property real slide: 0

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: root.gap * 0.8
                spacing: root.gap * 0.4
                transform: Translate { y: words.slide }

                Words {
                    Layout.fillWidth: true
                    plugin: root.plugin
                    text: root.shownStory ? root.shownStory.title : ""
                    wrapMode: Text.Wrap
                    maximumLineCount: panel.pictured ? (root.height > 170 ? 3 : 2) : 5
                    font.pixelSize: root.size
                    font.bold: true
                }

                RowLayout {
                    Layout.fillWidth: true
                    layoutDirection: root.plugin.shell.layoutDirection
                    spacing: root.gap * 0.6

                    Byline {
                        Layout.fillWidth: true
                        plugin: root.plugin
                        story: root.shownStory
                        size: Math.max(10, Math.round(root.size * 0.68))
                    }

                    Row {
                        visible: root.width > 260
                        layoutDirection: root.plugin.shell.layoutDirection
                        spacing: root.plugin.s(4)

                        Repeater {
                            model: root.deck.length

                            delegate: Rectangle {
                                required property int index
                                readonly property bool on: index === root.index % Math.max(1, root.deck.length)

                                width: on ? root.plugin.s(16) : root.plugin.s(6)
                                height: root.plugin.s(6)
                                radius: height / 2
                                color: on ? root.plugin.theme.mauve : root.plugin.theme.surface2

                                Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                                Behavior on color { ColorAnimation { duration: 300 } }
                            }
                        }
                    }
                }
            }
        }

        ParallelAnimation {
            id: fresh

            NumberAnimation { target: words; property: "opacity"; from: 0; to: 1; duration: 400; easing.type: Easing.OutCubic }
            NumberAnimation { target: words; property: "slide"; from: root.gap; to: 0; duration: 500; easing.type: Easing.OutQuint }
        }

        WidgetRemark { widget: root }
    }
}
