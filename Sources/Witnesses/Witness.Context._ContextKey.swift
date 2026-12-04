public import Dependency
import Witness

extension Witness.Context {

    @usableFromInline
    internal enum _ContextKey: Dependency.Key {}
}

extension Witness.Context._ContextKey {
    @usableFromInline
    static var liveValue: Witness.Context {
        Witness.Context(values: .init(), mode: .live)
    }

    @usableFromInline
    static var testValue: Witness.Context { liveValue }
}
