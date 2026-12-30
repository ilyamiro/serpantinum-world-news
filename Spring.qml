import QtQuick

NumberAnimation {
    property bool fast: false

    duration: fast ? 350 : 500
    easing.type: Easing.BezierSpline
    easing.bezierCurve: fast ? [0.42, 1.67, 0.21, 0.9, 1, 1] : [0.38, 1.21, 0.22, 1, 1, 1]
}
