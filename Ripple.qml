import QtQuick
import Quickshell.Widgets

Loader {
    id: root

    required property color ink
    required property real radius
    property point spot

    anchors.fill: parent
    active: false

    function start(x, y) {
        spot = Qt.point(x, y);
        active = false;
        active = true;
    }

    sourceComponent: ClippingRectangle {
        id: field

        color: "transparent"
        radius: root.radius

        Rectangle {
            id: wave

            property real reach: 0

            x: root.spot.x - reach
            y: root.spot.y - reach
            width: reach * 2
            height: reach * 2
            radius: reach
            color: root.ink
            opacity: 0.14
        }

        SequentialAnimation {
            running: true

            ParallelAnimation {
                NumberAnimation { target: wave; property: "reach"; to: Math.hypot(field.width, field.height); duration: 450; easing.type: Easing.OutCubic }
                SequentialAnimation {
                    PauseAnimation { duration: 150 }
                    NumberAnimation { target: wave; property: "opacity"; to: 0; duration: 350; easing.type: Easing.OutQuad }
                }
            }
            ScriptAction { script: root.active = false }
        }
    }
}
