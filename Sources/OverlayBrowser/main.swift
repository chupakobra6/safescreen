import AppKit
import OverlayBrowserCore

let processMode = OverlayBrowserProcessMode.self
let isHelper = CommandLine.arguments.contains(processMode.helperArgument)
let arguments = processMode.applicationArguments(from: CommandLine.arguments)
let destinations: URLArgumentParser.StartupDestinations
do {
    destinations = try URLArgumentParser.startupDestinations(from: arguments)
} catch {
    AppLog.error(.app, "invalid-local-e2e-destinations", [
        "reason": "expected a primary http://127.0.0.1:<port>/ URL and a --local-e2e-secondary-path=/path option"
    ])
    exit(EXIT_FAILURE)
}

let app = NSApplication.shared
let delegate: NSApplicationDelegate = isHelper
    ? OverlayBrowserAppDelegate(arguments: arguments, destinations: destinations)
    : OverlayBrowserHostAppDelegate(arguments: arguments)

app.delegate = delegate
app.setActivationPolicy(isHelper ? .accessory : .regular)
app.run()
