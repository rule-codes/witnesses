import Witness

extension Witness.Context {

    public final class Captured: Sendable {

        public let values: Witness.Values

        @inlinable
        public init() {
            self.values = Witness.Context.current
        }
    }
}

extension Witness {

    @available(*, deprecated, renamed: "Witness.Context.Captured")
    public typealias CapturedContext = Witness.Context.Captured
}

extension Witness.Context.Captured {

    @inlinable
    public func run<R, E: Swift.Error>(
        _ operation: () throws(E) -> R
    ) throws(E) -> R {
        try Witness.Context.with({ $0 = self.values }, operation: operation)
    }

    @inlinable
    nonisolated(nonsending)
        public func run<R, E: Swift.Error>(
            _ operation: nonisolated(nonsending) () async throws(E) -> R
        ) async throws(E) -> R
    {
        try await Witness.Context.with({ $0 = self.values }, operation: operation)
    }

    @available(*, deprecated, renamed: "run(_:)")
    @inlinable
    public func withValues<R, E: Swift.Error>(
        _ operation: () throws(E) -> R
    ) throws(E) -> R {
        try run(operation)
    }

    @available(*, deprecated, renamed: "run(_:)")
    @inlinable
    nonisolated(nonsending)
        public func withValues<R, E: Swift.Error>(
            _ operation: nonisolated(nonsending) () async throws(E) -> R
        ) async throws(E) -> R
    {
        try await run(operation)
    }
}
