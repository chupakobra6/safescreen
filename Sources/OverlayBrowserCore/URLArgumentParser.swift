import Foundation

public enum URLArgumentParser {
    public static let defaultURL = URL(string: "https://chatgpt.com/")!

    public struct StartupDestinations {
        public let primary: StartDestination
        public let secondary: URL
    }

    public enum StartupError: Error {
        case invalidLocalE2EDestinations
    }

    public static func startupDestinations(from arguments: [String]) throws -> StartupDestinations {
        let primary = destination(from: arguments)
        let localOption = "--local-e2e-secondary-path"
        let localOptions = arguments.dropFirst().filter { $0 == localOption || $0.hasPrefix(localOption + "=") }
        guard let option = localOptions.first else {
            return StartupDestinations(primary: primary, secondary: BrowserServiceTab.aiStudio.defaultURL)
        }

        let path = String(option.dropFirst(localOption.count + 1))
        guard localOptions.count == 1, path.hasPrefix("/"), !path.hasPrefix("//"),
              case .url(let url) = primary,
              var components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.scheme == "http", components.percentEncodedHost == "127.0.0.1",
              let port = components.port, (1...65535).contains(port),
              components.user == nil, components.password == nil else {
            throw StartupError.invalidLocalE2EDestinations
        }

        components.path = path
        components.query = nil
        components.fragment = nil
        guard let secondary = components.url else { throw StartupError.invalidLocalE2EDestinations }
        return StartupDestinations(primary: primary, secondary: secondary)
    }

    public static func destination(from arguments: [String]) -> StartDestination {
        guard let rawURL = arguments
            .dropFirst()
            .first(where: { argument in
                let trimmed = argument.trimmingCharacters(in: .whitespacesAndNewlines)
                return !trimmed.isEmpty && trimmed != "--" && !trimmed.hasPrefix("-")
            })
        else {
            return .url(defaultURL)
        }

        guard let url = normalizedURL(from: rawURL) else {
            return .fallbackStartPage
        }

        return .url(url)
    }

    public static func normalizedURL(from rawValue: String) -> URL? {
        let trimmed = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return nil
        }

        let candidate: String
        if trimmed.contains("://") {
            candidate = trimmed
        } else {
            candidate = "https://\(trimmed)"
        }

        guard
            let components = URLComponents(string: candidate),
            let scheme = components.scheme?.lowercased(),
            scheme == "http" || scheme == "https",
            let host = components.host,
            !host.isEmpty,
            let url = components.url
        else {
            return nil
        }

        return url
    }
}
