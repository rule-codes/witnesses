internal import Environment
internal import ISO_9899
import Synchronization
import Witness

extension Witness {

    internal enum Diagnostics {}
}

extension Witness.Diagnostics {

    private static let reported = Mutex<Set<ObjectIdentifier>>([])

    private static let strict: Bool =
        Environment.read("DEPENDENCIES_STRICT") == "1"

    static func testDefaultServedInLive<K: Witness.Key.Test>(_ key: K.Type)
    where K.Value: Copyable & Escapable {
        let message = """
            [swift-witnesses] Test default served in LIVE context: key '\(K.self)' \
            (value: \(K.Value.self)) has no liveValue (Witness.Key.Test-only) and was \
            resolved in .live mode with no explicit override or prepared value — its \
            testValue is standing in for production behavior. Register the value in the \
            app's composition root, or give the key a Witness.Key (liveValue) conformance \
            visible to the accessor's module. (di-composition-root-design.md §4.2)
            """
        #if DEBUG
            // swift-linter:disable:next fatal error outside tests
            // REASON: The README's law: a test-only key resolved in live mode traps in a debug build. A key read through a subscript has no error channel, and the trap is the point.
            fatalError(message)
        #else
            if strict {
                // swift-linter:disable:next fatal error outside tests
                // REASON: The README's law: DEPENDENCIES_STRICT=1 makes a test-only key resolved in live mode trap in a release build too. A key read through a subscript has no error channel.
                fatalError(message)
            }
            let first = reported.withLock { $0.insert(ObjectIdentifier(K.self)).inserted }
            if first {
                _ = (message + "\n").withCString { pointer in
                    unsafe ISO.`9899`.Stdio.put(pointer, to: .error)
                }
            }
        #endif
    }
}
