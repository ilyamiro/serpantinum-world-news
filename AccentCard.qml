import QtQuick
import QtQuick.Layouts
import qs as Shell
import qs.sdk
import qs.reusables

SettingsCard {
    id: root

    readonly property string moduleId: "p:" + plugin.id + "/news"
    readonly property string standard: "text"

    baseColor: Qt.alpha(plugin.theme.surface1, 0.35)

    SettingsRow {
        visible: Shell.PluginManager.settingsCards.some(card => card.barModule === root.moduleId)
        rootObj: root.rootObj
        settingId: "bar_" + root.moduleId + "_accent"
        searchKeywords: "accent color colour theme highlight palette " + root.plugin.name
        icon: "󰏘"
        title: Shell.I18n.t("guide.bar.accent.title", "Accent color")
        description: Shell.I18n.t("guide.bar.accent.desc", "Choose which theme color this module uses")

        ClickButton {
            Layout.alignment: Qt.AlignVCenter
            implicitHeight: root.rootObj.s(32)
            buttonText: Shell.I18n.t("guide.bar.accent.custom", "Custom")
            buttonIcon: "\uF040"
            accentColor: root.plugin.theme.mauve
            textColor: root.plugin.theme.crust
            cornerRadius: root.plugin.theme.borderRadius
            horizontalPadding: root.rootObj.s(14)
            iconFontSize: root.rootObj.s(14)
            textFontSize: root.rootObj.s(12)
            onTriggered: selector.openCustomPicker()
        }

        bottomContent: AccentSelector {
            id: selector
            Layout.fillWidth: true
            scaleFunc: value => root.rootObj.s(value)
            rootObj: root.rootObj
            names: [root.standard].concat(root.plugin.theme.accentNames.filter(name => name !== root.standard))
            value: root.plugin.setting("barAccent", root.standard)
            onSelected: value => root.plugin.setSetting("barAccent", value)
        }
    }
}
