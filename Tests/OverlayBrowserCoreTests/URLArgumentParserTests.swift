import Foundation
import Testing
@testable import OverlayBrowserCore

@Suite("URLArgumentParser")
struct URLArgumentParserTests {
    @Test
    func addsHTTPSWhenSchemeIsMissing() throws {
        let url = try #require(URLArgumentParser.normalizedURL(from: "example.com"))

        #expect(url.absoluteString == "https://example.com")
    }

    @Test
    func keepsHTTPSSchemeAndPath() throws {
        let url = try #require(URLArgumentParser.normalizedURL(from: "https://example.com/docs?q=stage0"))

        #expect(url.absoluteString == "https://example.com/docs?q=stage0")
    }

    @Test
    func keepsHTTPForLocalTesting() throws {
        let url = try #require(URLArgumentParser.normalizedURL(from: "http://localhost:8080/focus.html"))

        #expect(url.absoluteString == "http://localhost:8080/focus.html")
    }

    @Test
    func rejectsUnsupportedScheme() {
        #expect(URLArgumentParser.normalizedURL(from: "file:///tmp/test.html") == nil)
    }

    @Test
    func destinationUsesFirstMeaningfulURLArgument() throws {
        let expectedURL = try #require(URL(string: "https://example.com"))
        let destination = URLArgumentParser.destination(
            from: ["OverlayBrowser", "--ignored", "example.com"]
        )

        #expect(destination == .url(expectedURL))
    }

    @Test
    func destinationDefaultsToChatGPTWithoutURL() throws {
        let expectedURL = try #require(URL(string: "https://chatgpt.com/"))

        #expect(URLArgumentParser.defaultURL.absoluteString == "https://chatgpt.com/")
        #expect(URLArgumentParser.destination(from: ["OverlayBrowser"]) == .url(expectedURL))
    }

    @Test
    func destinationFallsBackToStartPageForInvalidURL() {
        #expect(
            URLArgumentParser.destination(from: ["OverlayBrowser", "file:///tmp/test.html"]) == .fallbackStartPage
        )
    }

    @Test
    func startupKeepsDefaultSecondaryTabWithAndWithoutPrimaryOverride() throws {
        let defaults = try URLArgumentParser.startupDestinations(from: ["OverlayBrowser"])
        #expect(defaults.primary == .url(URLArgumentParser.defaultURL))
        #expect(defaults.secondary == BrowserServiceTab.aiStudio.defaultURL)

        let custom = try #require(URL(string: "http://127.0.0.1:8080/primary?value=1"))
        let ordinary = try URLArgumentParser.startupDestinations(from: ["OverlayBrowser", custom.absoluteString])
        #expect(ordinary.primary == .url(custom))
        #expect(ordinary.secondary == BrowserServiceTab.aiStudio.defaultURL)
    }

    @Test
    func localE2EUsesBothFixtureDestinationsOnTheSameOrigin() throws {
        let primary = try #require(URL(string: "http://127.0.0.1:8080/primary?value=1"))
        let destinations = try URLArgumentParser.startupDestinations(from: [
            "OverlayBrowser", "--overlay-helper", primary.absoluteString,
            "--local-e2e-secondary-path=/secondary"
        ])

        #expect(destinations.primary == .url(primary))
        #expect(destinations.secondary.absoluteString == "http://127.0.0.1:8080/secondary")
    }

    @Test(arguments: [
        "https://example.com/", "http://localhost:8080/", "http://127.0.0.1/",
        "http://%31%32%37.0.0.1:8080/", "http://test@127.0.0.1:8080/", ""
    ])
    func invalidLocalE2EHasNoNetworkDestinations(primary: String) {
        #expect(throws: URLArgumentParser.StartupError.invalidLocalE2EDestinations) {
            try URLArgumentParser.startupDestinations(from: [
                "OverlayBrowser", primary, "--local-e2e-secondary-path=/secondary"
            ])
        }
    }

    @Test(arguments: [
        "--local-e2e-secondary-path", "--local-e2e-secondary-path=//example.com/",
        "--local-e2e-secondary-path=https://example.com/"
    ])
    func invalidLocalSecondaryPathFailsBeforeLaunch(option: String) {
        #expect(throws: URLArgumentParser.StartupError.invalidLocalE2EDestinations) {
            try URLArgumentParser.startupDestinations(from: ["OverlayBrowser", "http://127.0.0.1:8080/", option])
        }
    }

    @Test
    func fallbackStartPageContainsLaunchCommand() {
        #expect(StartPage.html.contains("Overlay Browser"))
        #expect(StartPage.html.contains("swift run OverlayBrowser"))
    }
}
