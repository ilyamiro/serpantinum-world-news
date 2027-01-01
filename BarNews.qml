import QtQuick
import Quickshell
import qs as Shell
import qs.sdk

BarFace {
    id: root

    readonly property var main: plugin ? plugin.main : null
    readonly property var story: main && !isPreview ? main.list("top")[0] || null : null
    readonly property string text: {
        if (isVertical || !plugin || plugin.setting("barText") === "none") return "";
        if (isPreview) return plugin.t("preview_headline", "Today's headline");
        return story ? story.title : "";
    }

    onClicked: if (!isPreview) togglePopup("news")
    onMiddleClicked: if (main) main.refresh()
    Component.onCompleted: count(1)
    Component.onDestruction: {
        hoverMenu.hide();
        count(-1);
    }

    function count(step) {
        if (main && !isPreview) main.faces += step;
    }

    Shell.HoverMenuController {
        id: hoverMenu

        function hide() {
            resetHover();
            isVisible = false;
        }
    }

    Item {
        parent: root
        anchors.fill: parent

        HoverHandler {
            enabled: !root.isPreview && root.main !== null
            onHoveredChanged: {
                if (!hovered) {
                    hoverMenu.itemExited();
                    return;
                }
                const point = root.anchorPointFor(root);
                const position = root.barWindow.barPosition;
                Shell.TrayMenuController.hide();
                Shell.PrivacyMenuController.hide();
                hoverMenu.hoveredItems++;
                hoverMenu.place(root.barWindow.screen, point.x, point.y, position === "right", position === "bottom", root.isVertical);
                hoverMenu.isVisible = !root.main.popupShown;
            }
        }
    }

    Connections {
        target: root.main

        function onPopupShownChanged() {
            hoverMenu.hide();
        }
    }

    Connections {
        target: Shell.TrayMenuController

        function onIsVisibleChanged() {
            if (Shell.TrayMenuController.isVisible) hoverMenu.hide();
        }
    }

    Connections {
        target: Shell.PrivacyMenuController

        function onIsVisibleChanged() {
            if (Shell.PrivacyMenuController.isVisible) hoverMenu.hide();
        }
    }

    Connections {
        target: root.isPreview ? null : root.barWindow

        function onBarPositionChanged() {
            hoverMenu.hide();
        }

        function onIsRevealedChanged() {
            if (!root.barWindow.isRevealed) hoverMenu.hide();
        }
    }

    LazyLoader {
        active: !root.isPreview && root.main !== null && root.barWindow !== null

        NewsPopout {
            plugin: root.plugin
            controller: hoverMenu
            bar: root.barWindow
            onClicked: story => {
                hoverMenu.hide();
                root.main.opening = story;
                if (!root.main.popupShown) root.togglePopup("news");
            }
        }
    }

    Row {
        spacing: root.s(6)

        PluginIcon {
            anchors.verticalCenter: parent.verticalCenter
            text: "󰎕"
            font.pixelSize: root.s(15)
            color: plugin.theme.accentColor(plugin.setting("barAccent", "text"))
        }

        PluginText {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.text !== ""
            width: Math.min(implicitWidth, root.s(220))
            text: root.text
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font.pixelSize: root.s(13)
            font.bold: true
        }
    }
}
