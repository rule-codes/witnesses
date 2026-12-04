public import Dependency
import Witness

extension Witness {

    public struct Context: Sendable {

        public var values: Values

        public var mode: Mode

        @usableFromInline
        internal init(values: Values, mode: Mode) {
            self.values = values
            self.mode = mode
        }
    }
}

extension Witness.Context {

    private static var _current: Witness.Context {
        var context = Dependency.Scope.current[_ContextKey.self]
        context.values._mode = context.mode
        if let store = Witness.Preparation.store {
            context.values._preparedRef = store
        }
        return context
    }
}

extension Witness.Context {

    public static var current: Witness.Values {
        _current.values
    }

    public static var mode: Mode {
        _current.mode
    }

    @available(*, deprecated, renamed: "mode")
    public static var currentMode: Mode {
        mode
    }
}

extension Witness.Context {

    public static subscript<K: Witness.Key>(key: K.Type) -> K.Value
    where K.Value: Copyable & Escapable {
        _current.values.value(for: key, mode: _current.mode)
    }

    public static subscript<K: Witness.Key.Test>(key: K.Type) -> K.Value
    where K.Value: Copyable & Escapable {
        _current.values.value(for: key, mode: _current.mode)
    }

    public static subscript<K: Dependency.Key>(key: K.Type) -> K.Value
    where K.Value: Copyable & Escapable {
        _current.values[K.self]
    }

    public static func value<K: Witness.Key>(
        _ key: K.Type
    ) -> Result<K.Value, Witness.Resolution.Error> where K.Value: Copyable & Escapable {
        .success(_current.values.value(for: key, mode: _current.mode))
    }

    public static func peek<K: Witness.Key, R>(
        _ key: K.Type,
        _ body: (borrowing K.Value) -> R
    ) -> R where K.Value: ~Copyable & Escapable {
        _current.values.withValue(for: key, mode: _current.mode, body)
    }

    @available(*, deprecated, renamed: "peek(_:_:)")
    public static func withValue<K: Witness.Key, R>(
        _ key: K.Type,
        _ body: (borrowing K.Value) -> R
    ) -> R where K.Value: ~Copyable & Escapable {
        peek(key, body)
    }

    /// Resolves a key whose value may be nonescapable from the mode's default only.
    ///
    /// A scope cannot hold a nonescapable value, so scope overrides and prepared values are not
    /// consulted. Code generic over `K.Value: ~Escapable` reaches this overload even when the
    /// concrete value is escapable and overridden; constrain `K.Value: Escapable` to see overrides.
    public static func peek<K: Witness.Key, R>(
        _ key: K.Type,
        _ body: (borrowing K.Value) -> R
    ) -> R where K.Value: ~Copyable & ~Escapable {
        _current.values.withDefaultValue(for: key, mode: _current.mode, body)
    }

    @available(*, deprecated, renamed: "peek(_:_:)")
    public static func withValue<K: Witness.Key, R>(
        _ key: K.Type,
        _ body: (borrowing K.Value) -> R
    ) -> R where K.Value: ~Copyable & ~Escapable {
        peek(key, body)
    }
}

extension Witness.Context {

    @inlinable
    public static func _withScope<T, E: Swift.Error>(
        mode: Mode? = nil,
        _ modify: (inout Witness.Values, inout Dependency::Dependency.Values) -> Void,
        operation: () throws(E) -> T
    ) throws(E) -> T {
        try Dependency.Scope.with(
            { l1Values in
                var context = l1Values[_ContextKey.self]
                if let mode {
                    context.mode = mode
                    l1Values.isTestContext = (mode == .test)
                }
                modify(&context.values, &l1Values)
                l1Values[_ContextKey.self] = context
            },
            operation: operation
        )
    }

    @inlinable
    nonisolated(nonsending)
        public static func _withScope<T, E: Swift.Error>(
            mode: Mode? = nil,
            _ modify: (inout Witness.Values, inout Dependency::Dependency.Values) -> Void,
            operation: nonisolated(nonsending) () async throws(E) -> T
        ) async throws(E) -> T
    {
        try await Dependency.Scope.with(
            { l1Values in
                var context = l1Values[_ContextKey.self]
                if let mode {
                    context.mode = mode
                    l1Values.isTestContext = (mode == .test)
                }
                modify(&context.values, &l1Values)
                l1Values[_ContextKey.self] = context
            },
            operation: operation
        )
    }
}

extension Witness.Context {

    public static func with<T, E: Swift.Error>(
        _ modify: (inout Witness.Values) -> Void,
        operation: () throws(E) -> T
    ) throws(E) -> T {
        try _withScope(
            { witnessValues, _ in
                modify(&witnessValues)
            },
            operation: operation
        )
    }

    public static func with<T, E: Swift.Error>(
        mode: Mode,
        _ modify: ((inout Witness.Values) -> Void)? = nil,
        operation: () throws(E) -> T
    ) throws(E) -> T {
        try _withScope(
            mode: mode,
            { witnessValues, _ in
                modify?(&witnessValues)
            },
            operation: operation
        )
    }
}

extension Witness.Context {

    nonisolated(nonsending)
        public static func with<T, E: Swift.Error>(
            _ modify: (inout Witness.Values) -> Void,
            operation: nonisolated(nonsending) () async throws(E) -> T
        ) async throws(E) -> T
    {
        try await _withScope(
            { witnessValues, _ in
                modify(&witnessValues)
            },
            operation: operation
        )
    }

    nonisolated(nonsending)
        public static func with<T, E: Swift.Error>(
            mode: Mode,
            _ modify: ((inout Witness.Values) -> Void)? = nil,
            operation: nonisolated(nonsending) () async throws(E) -> T
        ) async throws(E) -> T
    {
        try await _withScope(
            mode: mode,
            { witnessValues, _ in
                modify?(&witnessValues)
            },
            operation: operation
        )
    }
}

extension Witness.Context {

    @available(*, deprecated, message: "rewrite: with(mode: .test, operation: $0)")
    public static func withTest<T, E: Swift.Error>(
        operation: () throws(E) -> T
    ) throws(E) -> T {
        try with(mode: .test, operation: operation)
    }

    @available(*, deprecated, message: "rewrite: with(mode: .test, $0, operation: $1)")
    public static func withTest<T, E: Swift.Error>(
        _ modify: ((inout Witness.Values) -> Void)?,
        operation: () throws(E) -> T
    ) throws(E) -> T {
        try with(mode: .test, modify, operation: operation)
    }

    @available(*, deprecated, message: "rewrite: with(mode: .preview, operation: $0)")
    public static func withPreview<T, E: Swift.Error>(
        operation: () throws(E) -> T
    ) throws(E) -> T {
        try with(mode: .preview, operation: operation)
    }

    @available(*, deprecated, message: "rewrite: with(mode: .preview, $0, operation: $1)")
    public static func withPreview<T, E: Swift.Error>(
        _ modify: ((inout Witness.Values) -> Void)?,
        operation: () throws(E) -> T
    ) throws(E) -> T {
        try with(mode: .preview, modify, operation: operation)
    }
}

extension Witness.Context {

    @available(*, deprecated, message: "rewrite: with(mode: .test, operation: $0)")
    nonisolated(nonsending)
        public static func withTest<T, E: Swift.Error>(
            operation: nonisolated(nonsending) () async throws(E) -> T
        ) async throws(E) -> T
    {
        try await with(mode: .test, operation: operation)
    }

    @available(*, deprecated, message: "rewrite: with(mode: .test, $0, operation: $1)")
    nonisolated(nonsending)
        public static func withTest<T, E: Swift.Error>(
            _ modify: ((inout Witness.Values) -> Void)?,
            operation: nonisolated(nonsending) () async throws(E) -> T
        ) async throws(E) -> T
    {
        try await with(mode: .test, modify, operation: operation)
    }

    @available(*, deprecated, message: "rewrite: with(mode: .preview, operation: $0)")
    nonisolated(nonsending)
        public static func withPreview<T, E: Swift.Error>(
            operation: nonisolated(nonsending) () async throws(E) -> T
        ) async throws(E) -> T
    {
        try await with(mode: .preview, operation: operation)
    }

    @available(*, deprecated, message: "rewrite: with(mode: .preview, $0, operation: $1)")
    nonisolated(nonsending)
        public static func withPreview<T, E: Swift.Error>(
            _ modify: ((inout Witness.Values) -> Void)?,
            operation: nonisolated(nonsending) () async throws(E) -> T
        ) async throws(E) -> T
    {
        try await with(mode: .preview, modify, operation: operation)
    }
}
