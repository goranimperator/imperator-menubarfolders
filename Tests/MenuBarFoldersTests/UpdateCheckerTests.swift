// The same file in Imperator MenuBarFolders and Imperator DockFolders, as UpdateChecker.swift is.
import Foundation
import Testing
#if canImport(MenuBarFolders)
@testable import MenuBarFolders   // the DockFolders tests are built together with the code
#endif

/// Every checker here has settings of its own and an answer of its own: nothing asks GitHub.
struct UpdateCheckerTests {
    private struct NoAnswer: Error {}

    /// Kept in a file of its own in the temporary directory. By name alone they would land beside
    /// the user's own settings, one file for every test.
    private func settings() -> UserDefaults {
        let file = FileManager.default.temporaryDirectory.appending(path: "UpdateCheckerTests-\(UUID().uuidString)")
        return UserDefaults(suiteName: file.path(percentEncoded: false))!
    }

    private func checker(_ settings: UserDefaults, version: String = "1.0", latest: String?, code: Int = 200) -> UpdateChecker {
        let checker = UpdateChecker(defaults: settings, version: version)
        checker.fetch = { request in
            guard let latest else { throw NoAnswer() }
            let page = "https://github.com/\(AppIdentity.repoSlug)/releases/tag/v\(latest)"
            return (Data(#"{"tag_name":"v\#(latest)","html_url":"\#(page)"}"#.utf8),
                    HTTPURLResponse(url: request.url!, statusCode: code, httpVersion: nil, headerFields: nil)!)
        }
        return checker
    }

    @Test func versionsCompareByNumber() {
        #expect(UpdateChecker.isNewer("1.0.10", than: "1.0.9"))
        #expect(UpdateChecker.isNewer("1.1.5.1", than: "1.1.5"))
        #expect(!UpdateChecker.isNewer("1.1.5", than: "1.1.5.0"))
        #expect(!UpdateChecker.isNewer("1.2.1-beta", than: "1.2.1"))
        #expect(!UpdateChecker.isNewer("1.2.x", than: "1.0"))
    }

    @Test func onlyAGitHubPageOpens() {
        #expect(UpdateChecker.isOpenable(URL(string: "https://github.com/a/b/releases")!))
        #expect(!UpdateChecker.isOpenable(URL(string: "http://github.com/a/b")!))
        #expect(!UpdateChecker.isOpenable(URL(string: "https://github.com.example.com/a")!))
        #expect(!UpdateChecker.isOpenable(URL(string: "file:///Applications")!))
    }

    @Test func theLineSaysWhatTheCheckFound() async {
        let newer = checker(settings(), latest: "1.1")
        #expect(newer.statusText == "Version 1.0")
        await newer.check()
        #expect(newer.statusText == "Version 1.1 is available, you have 1.0")

        let same = checker(settings(), latest: "1.0")
        await same.check()
        #expect(same.statusText == "Up to date, version 1.0")

        let refused = checker(settings(), latest: "1.1", code: 403)
        await refused.check()
        #expect(refused.statusText == "Could not reach GitHub")
        #expect(refused.available == nil)
    }

    @Test func aFailedCheckKeepsTheUpdateItKnows() async {
        let settings = settings()
        let checker = checker(settings, latest: "1.1")
        await checker.check()
        checker.fetch = { _ in throw NoAnswer() }
        await checker.check()
        #expect(checker.status == .failed)
        #expect(checker.available?.version == "1.1")
    }

    /// The check runs once a day and the notification comes once per version, so an update that
    /// was only held in memory was gone from the settings after a restart.
    @Test func aKnownUpdateIsStillThereAfterARestart() async {
        let settings = settings()
        await checker(settings, latest: "1.1").check()
        #expect(checker(settings, latest: nil).available?.version == "1.1")
    }

    @Test func anUpdateThatHasBeenInstalledIsForgotten() async {
        let settings = settings()
        await checker(settings, latest: "1.1").check()
        #expect(checker(settings, version: "1.1", latest: nil).available == nil)
    }

    @Test func switchingTheCheckOffForgetsTheUpdate() async {
        let settings = settings()
        let checker = checker(settings, latest: "1.1")
        await checker.check()
        settings.set(false, forKey: UpdateChecker.enabledKey)
        checker.refreshSchedule()
        #expect(checker.available == nil)
        #expect(self.checker(settings, latest: nil).available == nil)
    }

    @Test func anAnswerThatComesAfterTheSwitchWentOffIsThrownAway() async {
        let settings = settings()
        let checker = checker(settings, latest: "1.1")
        let answer = checker.fetch
        checker.fetch = { [weak checker] request in
            settings.set(false, forKey: UpdateChecker.enabledKey)
            checker?.refreshSchedule()
            return try await answer(request)
        }
        await checker.check()
        #expect(checker.available == nil)
        #expect(checker.status == .idle)
    }

    @Test func theRequestCarriesNothingButTheNameAndVersion() async {
        let checker = checker(settings(), latest: "1.0")
        var sent: URLRequest?
        let answer = checker.fetch
        checker.fetch = { request in
            sent = request
            return try await answer(request)
        }
        await checker.check()
        #expect(sent?.url?.absoluteString == "https://api.github.com/repos/\(AppIdentity.repoSlug)/releases/latest")
        #expect(sent?.allHTTPHeaderFields == ["Accept": "application/vnd.github+json",
                                              "User-Agent": AppIdentity.name.replacingOccurrences(of: " ", with: "-") + "/1.0"])
        #expect(sent?.httpBody == nil)
    }
}
