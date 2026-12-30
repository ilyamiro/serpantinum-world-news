import QtQuick
import Quickshell
import Quickshell.Wayland
import QtQuick.Layouts
import qs as Shell
import qs.reusables
import qs.sdk

PanelWindow {
    id: root

    property var plugin: null
    property var controller: null
    property var bar: null

    readonly property var main: plugin.main
    readonly property var stories: controller.isVisible || visible ? main.list("top").slice(0, 5) : []

    signal clicked(var story)

    screen: root.controller.screen

    WlrLayershell.namespace: "serpantinum-plugin-" + plugin.id
    WlrLayershell.layer: WlrLayer.Overlay
    focusable: false
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    mask: Region {
        item: (root.isVisible || menuContainer.animProgress > 0.001) ? menuContainer : null
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    function s(val) { return root.plugin.s(val); }

    property bool isVisible: root.controller.isVisible
    property real targetX: root.controller.targetX
    property real targetY: root.controller.targetY
    property bool alignRight: root.controller.alignRight
    property bool alignBottom: root.controller.alignBottom
    property bool isSideBar: root.controller.isSideBar

    property bool snapPlacement: false
    readonly property string placementKey: (root.controller.screen ? root.controller.screen.name : "") + "|" + alignRight + "|" + alignBottom + "|" + isSideBar
    function releaseSnap() { snapPlacement = false; }
    onPlacementKeyChanged: {
        snapPlacement = true;
        Qt.callLater(releaseSnap);
    }

    readonly property bool glidePlacement: isVisible && menuContainer.animProgress > 0.5 && !snapPlacement

    Behavior on targetX {
        enabled: root.glidePlacement
        NumberAnimation {
            duration: 180
            easing.type: Easing.OutCubic
        }
    }

    Behavior on targetY {
        enabled: root.glidePlacement
        NumberAnimation {
            duration: 180
            easing.type: Easing.OutCubic
        }
    }

    Connections {
        target: Shell.Config
        function onSettingsLoaded() { root.controller.hide(); }
    }

    readonly property string barStyle: Shell.SurfaceRegistry.barStyle

    onBarStyleChanged: {
        if (mountedReady) root.controller.hide();
    }

    readonly property bool isFill: Shell.SurfaceRegistry.isFillBar
    readonly property bool isSolid: Shell.SurfaceRegistry.isSolidBar || Shell.SurfaceRegistry.isFillBar
    readonly property real barHeight: s(Shell.SurfaceRegistry.barRawHeight)

    property real cornerRadius: {
        let raw = root.plugin.theme.borderRadius;
        let threshold = s(32);
        let maxLimit = s(44);
        if (raw <= threshold) {
            return Math.max(0, raw);
        }
        let excess = raw - threshold;
        let range = maxLimit - threshold;
        return threshold + range * (1.0 - Math.exp(-excess / range));
    }

    property real menuMargin: isSolid ? 0 : s(20)

    readonly property bool hasBarSpan: (isSideBar ? bar.currentBarMaxY : bar.currentBarMaxX) > (isSideBar ? bar.currentBarMinY : bar.currentBarMinX)
    readonly property real spanStart: hasBarSpan ? (isSideBar ? bar.currentBarMinY : bar.currentBarMinX) : 0
    readonly property real spanEnd: hasBarSpan ? (isSideBar ? bar.currentBarMaxY : bar.currentBarMaxX) : (isSideBar ? height : width)

    function fitToBar(pos, len, lo, hi) {
        let extent = hi + len + lo;
        return Shell.SurfaceRegistry.fitToBar(pos, len, hasBarSpan ? spanStart : 0, hasBarSpan ? spanEnd : 0, extent, lo, barEndRadius, cornerRadius, isSolid);
    }

    property bool mountedReady: false
    Component.onCompleted: Qt.callLater(function() { root.mountedReady = true; })

    SpringProgress {
        id: reveal
        open: root.mountedReady && root.isVisible
        openDuration: 520
        closeDuration: 150
    }

    visible: reveal.active

    property real menuWidth: s(380)
    property real menuHeight: info.implicitHeight + s(24)

    Behavior on menuHeight {
        enabled: root.glidePlacement
        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
    }

    property real clampedX: {
        let w = menuWidth;
        let x = 0;
        if (isSideBar) {
            if (alignRight) {
                let barEdge = (targetX > root.width / 2) ? targetX : (root.width - barHeight);
                x = isSolid ? (root.width - barHeight - w) : (barEdge - w - menuMargin);
            } else {
                let barEdge = (targetX > 0 && targetX < root.width / 2) ? targetX : barHeight;
                x = isSolid ? barHeight : (barEdge + menuMargin);
            }
        } else {
            x = targetX - (w / 2);
        }
        let edgeBound = (isSolid && !isSideBar) ? (cornerRadius + s(4)) : s(8);
        x = Math.max(edgeBound, Math.min(root.width - w - edgeBound, x));
        if (!isSideBar) x = fitToBar(x, w, edgeBound, root.width - w - edgeBound);
        return Math.round(x);
    }

    property real clampedY: {
        let h = menuHeight;
        let y = 0;
        if (isSideBar) {
            y = targetY - (h / 2);
        } else {
            if (alignBottom) {
                let barEdge = (targetY > root.height / 2) ? targetY : (root.height - barHeight);
                y = isSolid ? (root.height - barHeight - h) : (barEdge - h - menuMargin);
            } else {
                let barEdge = (targetY > 0 && targetY < root.height / 2) ? targetY : barHeight;
                y = isSolid ? barHeight : (barEdge + menuMargin);
            }
        }
        let edgeBound = (isSolid && isSideBar) ? (cornerRadius + s(4)) : s(8);
        y = Math.max(edgeBound, Math.min(root.height - h - edgeBound, y));
        if (isSideBar) y = fitToBar(y, h, edgeBound, root.height - h - edgeBound);
        return Math.round(y);
    }

    readonly property real barEndRadius: Math.min(isFill ? s(12) : root.plugin.theme.borderRadius, barHeight / 2)

    readonly property bool startOnBar: (isSideBar ? clampedY : clampedX) >= spanStart + barEndRadius - 1
    readonly property bool endOnBar: (isSideBar ? clampedY + menuHeight : clampedX + menuWidth) <= spanEnd - barEndRadius + 1

    AttachedSurface {
        rects: menuContainer.animProgress > 0.001 ? [Shell.SurfaceRegistry.itemSurfaceRect(menuContainer, menuBox)] : []
        visible: rects.length > 0
        opacity: menuContainer.opacity
        kind: "serpantinum-world-news"
        attachTo: root.isSolid ? ["bar"] : []
        publishShape: root.isSolid
        filletRadius: root.cornerRadius
    }

    Item {
        id: menuContainer

        readonly property real animProgress: reveal.value

        x: {
            if (root.isSolid) {
                if (root.isSideBar) {
                    if (root.alignRight) {
                        return root.clampedX + (root.menuWidth - width);
                    }
                    return root.clampedX;
                }
                return root.clampedX;
            }
            let slideOffset = root.s(16) * (1.0 - animProgress);
            if (root.isSideBar) {
                return root.alignRight ? (root.clampedX + slideOffset) : (root.clampedX - slideOffset);
            }
            return root.clampedX;
        }

        y: {
            if (root.isSolid) {
                if (!root.isSideBar) {
                    if (root.alignBottom) {
                        return root.clampedY + (root.menuHeight - height);
                    }
                    return root.clampedY;
                }
                return root.clampedY;
            }
            let slideOffset = root.s(16) * (1.0 - animProgress);
            if (!root.isSideBar) {
                return root.alignBottom ? (root.clampedY + slideOffset) : (root.clampedY - slideOffset);
            }
            return root.clampedY;
        }

        width: {
            if (root.isSolid && root.isSideBar) {
                return root.menuWidth * animProgress;
            }
            return root.menuWidth;
        }

        height: {
            if (root.isSolid && !root.isSideBar) {
                return root.menuHeight * animProgress;
            }
            return root.menuHeight;
        }

        opacity: root.isSolid ? ((root.isVisible || animProgress > 0.001) ? 1.0 : 0.0) : Math.max(0.0, Math.min(1.0, animProgress * 1.5))
        scale: !root.isSolid ? (0.92 + (0.08 * animProgress)) : 1.0

        transformOrigin: {
            if (root.isSideBar) {
                return root.alignRight ? Item.Right : Item.Left;
            }
            return root.alignBottom ? Item.Bottom : Item.Top;
        }

        Rectangle {
            id: menuBox
            anchors.fill: parent
            color: "transparent"
            radius: root.cornerRadius
            readonly property bool flatCorners: root.isSolid
            topLeftRadius: (flatCorners && root.startOnBar && (root.isSideBar ? !root.alignRight : !root.alignBottom)) ? 0 : root.cornerRadius
            topRightRadius: (flatCorners && (root.isSideBar ? root.startOnBar && root.alignRight : root.endOnBar && !root.alignBottom)) ? 0 : root.cornerRadius
            bottomLeftRadius: (flatCorners && (root.isSideBar ? root.endOnBar && !root.alignRight : root.startOnBar && root.alignBottom)) ? 0 : root.cornerRadius
            bottomRightRadius: (flatCorners && root.endOnBar && (root.isSideBar ? root.alignRight : root.alignBottom)) ? 0 : root.cornerRadius
            clip: true

            HoverHandler {
                id: menuHoverHandler
                onHoveredChanged: {
                    root.controller.menuHovered = hovered;
                    if (hovered) {
                        root.controller.cancelHide();
                    } else {
                        root.controller.requestHide();
                    }
                }
            }

            ColumnLayout {
                id: info

                anchors.centerIn: parent
                width: root.menuWidth - root.s(24)
                spacing: root.s(4)

                RowLayout {
                    Layout.fillWidth: true
                    Layout.margins: root.s(6)
                    layoutDirection: root.plugin.shell.layoutDirection

                    Words {
                        Layout.fillWidth: true
                        plugin: root.plugin
                        text: root.plugin.t("top", "Top stories")
                        font.bold: true
                        font.pixelSize: root.s(14)
                    }

                    Words {
                        visible: root.main.updated > 0
                        plugin: root.plugin
                        text: root.main.clockText(root.main.updated)
                        color: root.plugin.theme.subtext0
                        font.pixelSize: root.s(12)
                    }
                }

                Repeater {
                    model: root.stories

                    delegate: StoryRow {
                        required property var modelData

                        Layout.fillWidth: true
                        plugin: root.plugin
                        story: modelData
                        gap: root.s(6)
                        onOpened: root.clicked(modelData)
                    }
                }

                Words {
                    Layout.fillWidth: true
                    Layout.margins: root.s(6)
                    visible: root.stories.length === 0
                    plugin: root.plugin
                    text: root.main.notice || root.plugin.t("loading", "Loading the news…")
                    wrapMode: Text.Wrap
                    color: root.plugin.theme.subtext0
                }
            }
        }
    }
}
