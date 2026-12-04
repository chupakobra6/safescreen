import Darwin

func fail(_ message: String) -> Never {
    fputs("\(message)\n", stderr)
    exit(EXIT_FAILURE)
}

guard CommandLine.arguments.count == 3 else {
    fail("Usage: replace-app-bundle.swift <staged bundle> <installed bundle>")
}

let staged = CommandLine.arguments[1]
let installed = CommandLine.arguments[2]

if renamex_np(staged, installed, UInt32(RENAME_EXCL)) == 0 {
    exit(EXIT_SUCCESS)
}

var failure = errno
if failure == EEXIST {
    // Both bundles are on the same volume. The old bundle moves to staging for cleanup.
    if renamex_np(staged, installed, UInt32(RENAME_SWAP)) == 0 {
        exit(EXIT_SUCCESS)
    }
    failure = errno
}

fail("Cannot replace \(installed): \(String(cString: strerror(failure)))")
