import Foundation
import Testing
@testable import MenuApp

private let resources = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    .appendingPathComponent("Resources", isDirectory: true)

private let guides = [
    "en": "", "zh-Hans": "/blob/main/README.zh-Hans.md",
    "zh-Hant": "/blob/main/README.zh-Hant.md", "ja": "/blob/main/README.ja.md", "ko": "/blob/main/README.ko.md",
]

private func table(_ language: String, name: String = "Localizable") throws -> [String: String] {
    let path = resources.appendingPathComponent("\(language).lproj/\(name).strings")
    let data = try Data(contentsOf: path)
    let values = try PropertyListSerialization.propertyList(from: data, format: nil)
    return try #require(values as? [String: String])
}

@Test func localizedPermissionsMatchTheAppManifest() throws {
    let raw = try Data(contentsOf: resources.appendingPathComponent("Info.plist"))
    let plist = try PropertyListSerialization.propertyList(from: raw, format: nil)
    let info = try #require(plist as? [String: Any])
    let languages = try #require(info["CFBundleLocalizations"] as? [String])
    #expect(Set(languages) == Set(guides.keys))
    let usage = info.compactMapValues { $0 as? String }.filter { $0.key.hasSuffix("UsageDescription") }
    #expect(usage.count == 4)
    for language in languages {
        let prompts = try table(language, name: "InfoPlist")
        #expect(Set(prompts.keys) == Set(usage.keys))
        #expect(prompts.values.allSatisfy { !$0.isEmpty })
        let shortcutAccess = try #require(prompts["NSAccessibilityUsageDescription"])
        #expect(!shortcutAccess.contains("Codex") && !shortcutAccess.contains("ChatGPT"))
        if language == "en" { #expect(prompts == usage) }
    }
}

@Test @MainActor func localizedLabelsKeepTheirArgumentsAndStoredSettings() throws {
    let original = try table("zh-Hans")
    // The pane IDs already exist in preferences from earlier releases.
    let tabs = Hub.Section.allCases.map(\.rawValue)
    #expect(tabs == ["设备", "快捷键", "试按"])
    for language in guides.keys {
        let strings = try table(language)
        #expect(Set(strings.keys) == Set(original.keys))
        for (key, value) in strings {
            #expect(!value.isEmpty, "\(language): \(key)")
            #expect(
                key.components(separatedBy: "%@").count == value.components(separatedBy: "%@").count,
                "\(language): \(key)")
            #expect(!value.replacingOccurrences(of: "%@", with: "").contains("%"))
        }
        let titles = tabs.compactMap { strings[$0] }
        #expect(Set(titles).count == 3)
        if language != "zh-Hans" { #expect(Set(titles).isDisjoint(with: tabs)) }
        for key in [
            "接收器优先", "蓝牙优先", "仅接收器", "仅蓝牙", "接收器", "接收器音频", "已连接 · 备用",
            "按一次结束", "辅助功能", "授权…", "打开设置…", "仅使用听写", "恢复听写快捷键",
            "检查更新", "更新", "重试", "重启音频…", "重启系统音频", "重启音频", "测试听写", "听写条", "虚拟输入", "音频信号", "当前未使用", "诊断…", "系统发键权限", "未发送", "试按配对键", "复制诊断信息", UpdateIssue.changed.rawValue, UpdateIssue.tools.rawValue, UpdateIssue.keychain.rawValue,
            "在设置侧栏中选择「语音」", "在「常规」中选择麦克风", "麦克风", "在「听写」中设置单击快捷键", "全局听写",
            "单击快捷键", "当前听写快捷键", "返回步骤", "查看截图", "完成",
            "配置 Codex", "无法打开 ChatGPT 设置。", "查看配置指南", "在「语音」中选择「%@」，将全局听写的「单击快捷键」设为 %@。",
            "按下组合键，或轻点修饰键一至两次。按 Esc 取消。",
            "再按一次 %@ 设为双击，否则保存单击。",
            "连按两次 %@",
            DeliveryStatus.interrupted.rawValue,
        ] {
            #expect(strings[key] != nil, "\(language): \(key)")
        }
    }
}

@Test func homebrewInstructionsStayInEnglishAndMatchTheDevicePane() throws {
    let template = resources.deletingLastPathComponent().appendingPathComponent("Distribution/dji-vibe-mic.rb.in")
    let recipe = try String(contentsOf: template, encoding: .utf8)
    let start = try #require(recipe.range(of: "caveats <<~EOS\n"))
    let end = try #require(recipe[start.upperBound...].range(of: "\n  EOS"))
    let caveats = String(recipe[start.upperBound..<end.lowerBound])
    #expect(caveats.allSatisfy { $0.isASCII })
    let english = try table("en")
    for key in ["设备", "配置 Codex", "测试听写", "虚拟麦克风", "待加载"] {
        let label = try #require(english[key])
        #expect(caveats.contains(label))
    }
    #expect(!caveats.contains("Open dji-vibe-mic"))
    #expect(recipe.components(separatedBy: "--open-on-first-install").count == 2)
}

@MainActor @Test func updateAndRepairLinksFollowTheInterfaceLanguage() {
    for (language, page) in guides {
        #expect(ProjectLinks.guide(language).absoluteString == ProjectLinks.repository + page)
    }
    #expect(ProjectLinks.guide(nil) == ProjectLinks.guide("en"))
    #expect(ProjectLinks.guide("de") == ProjectLinks.guide("en"))
    #expect(ProjectLinks.migrate.fragment == "install")
    #expect(ProjectLinks.repair.fragment == "repair")
}

@Test func chineseSystemPreferencesUseTheRequestedScript() throws {
    let raw = try Data(contentsOf: resources.appendingPathComponent("Info.plist"))
    let plist = try PropertyListSerialization.propertyList(from: raw, format: nil)
    let info = try #require(plist as? [String: Any])
    let languages = try #require(info["CFBundleLocalizations"] as? [String])
    for (locale, expected) in [
        ("zh-TW", "zh-Hant"), ("zh-HK", "zh-Hant"), ("zh-MO", "zh-Hant"),
        ("zh-CN", "zh-Hans"), ("zh-SG", "zh-Hans"), ("zh-Hans-HK", "zh-Hans"),
    ] {
        let match = Bundle.preferredLocalizations(from: languages, forPreferences: [locale, "en"])
        #expect(match.first == expected, "\(locale)")
    }
    let traditional = try table("zh-Hant")
    #expect(traditional["听写"] == "聽寫")
    #expect(traditional["发送"] == "送出")
    #expect(traditional["撤销"] == "還原")
    #expect(traditional["按一次结束"] == "按一次結束")
}

@MainActor @Test func languageOverrideRestoresAndResetsWithoutChangingSystemPreferences() throws {
    let domain = "language.test." + UUID().uuidString
    let defaults = try #require(UserDefaults(suiteName: domain))
    defer { defaults.removePersistentDomain(forName: domain) }
    let resources = try #require(Bundle(url: resources))
    let language = AppLanguage(defaults: defaults, resources: resources)
    let original = language.code
    #expect(language.choice == .system)
    #expect(Set(AppLanguage.Choice.allCases.dropFirst().map(\.rawValue)) == Set(guides.keys))
    for choice in AppLanguage.Choice.allCases where choice != .system {
        language.choice = choice
        let restored = AppLanguage(defaults: defaults, resources: resources)
        let expected = try table(choice.rawValue)
        for instance in [language, restored] {
            #expect(instance.choice == choice)
            #expect(instance.locale.identifier == choice.rawValue)
            #expect(ProjectLinks.guide(instance.code).absoluteString == ProjectLinks.repository + (guides[choice.rawValue] ?? ""))
            for key in ["设备", "界面语言", "跟随系统", "听写", "校准…", "配置 Codex", "软件更新", "已暂停"] {
                #expect(instance.bundle.localizedString(forKey: key, value: nil, table: nil) == expected[key])
            }
            let translated = String(localized: "请选择「\(String("test"))」", bundle: instance.bundle, locale: instance.locale)
            #expect(translated == expected["请选择「%@」"]?.replacingOccurrences(of: "%@", with: "test"))
        }
    }
    #expect(defaults.persistentDomain(forName: domain)?["AppleLanguages"] == nil)
    language.choice = .system
    #expect(language.code == original)
    #expect(defaults.persistentDomain(forName: domain)?["interfaceLanguage"] == nil)
    defaults.set("unknown", forKey: "interfaceLanguage")
    #expect(AppLanguage(defaults: defaults, resources: resources).choice == .system)
}
