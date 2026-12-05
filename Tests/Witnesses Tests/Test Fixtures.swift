import Async_Lifecycle
import Either
import Testing
public import Witnesses

enum Fixture {}

extension Fixture {
    @Witness
    struct API: Sendable {
        var fetch: @Sendable (_ id: Int) async throws(Witness.Unimplemented.Error) -> String
        var update: @Sendable (_ id: Int, _ value: String) async throws(Witness.Unimplemented.Error) -> Void
    }
}

extension Fixture {
    @Witness(.mock)
    struct Mockable: Sendable {
        var fetchUser: @Sendable (_ id: Int) async throws(Witness.Unimplemented.Error) -> String
        var getCount: @Sendable () throws(Witness.Unimplemented.Error) -> Int
        var deleteUser: @Sendable (_ id: Int) async throws(Witness.Unimplemented.Error) -> Void
    }
}

extension Fixture {
    struct Handle: Sendable {
        let id: Int
    }
}

extension Fixture {
    @Witness
    struct Borrowing: Sendable {
        var borrow: @Sendable (_ handle: borrowing Fixture.Handle) throws(Witness.Unimplemented.Error) -> Int
        var consume: @Sendable (_ handle: consuming Fixture.Handle) throws(Witness.Unimplemented.Error) -> Void
        var mutate: @Sendable (_ buffer: inout [UInt8]) throws(Witness.Unimplemented.Error) -> Int
        var mixed:
            @Sendable (_ handle: borrowing Fixture.Handle, _ count: Int, _ buffer: inout [UInt8])
                throws(Witness.Unimplemented.Error) -> Void
    }
}

extension Fixture {
    struct Unique: ~Copyable, Sendable {
        let id: Int
    }
}

extension Fixture.Unique {
    struct Provider: Witness.Key, Sendable {
    }
}

extension Fixture.Unique.Provider {
    typealias Value = Fixture.Unique

    static var liveValue: Fixture.Unique { Fixture.Unique(id: 1) }
    static var testValue: Fixture.Unique { Fixture.Unique(id: 99) }
    static var previewValue: Fixture.Unique { Fixture.Unique(id: 50) }
}

extension Fixture.Unique {
    struct Token: Witness.Key, Sendable {
    }
}

extension Fixture.Unique.Token {
    typealias Value = Fixture.Unique

    static var liveValue: Fixture.Unique { Fixture.Unique(id: 1000) }
    static var testValue: Fixture.Unique { Fixture.Unique(id: 9999) }
    static var previewValue: Fixture.Unique { Fixture.Unique(id: 5000) }
}

extension Fixture {
    struct Scoped: ~Copyable, ~Escapable, Sendable {
        let id: Int
    }
}

extension Fixture.Scoped {
    struct Provider: Witness.Key, Sendable {
    }
}

extension Fixture.Scoped.Provider {
    typealias Value = Fixture.Scoped

    static var liveValue: Fixture.Scoped { fatalError("A nonescapable value requires a scope") }
    static var testValue: Fixture.Scoped { fatalError("A nonescapable value requires a scope") }
    static var previewValue: Fixture.Scoped { fatalError("A nonescapable value requires a scope") }
}

extension Fixture {
    @Witness
    struct Driver: Sendable {
        let capabilities: Int
        let create: @Sendable () throws(Witness.Unimplemented.Error) -> String
        let operate:
            @Sendable (_ handle: borrowing Fixture.Handle, _ count: Int) throws(Witness.Unimplemented.Error)
                -> Void
        let close: @Sendable (_ handle: consuming Fixture.Handle) throws(Witness.Unimplemented.Error) -> Void
    }
}

extension Fixture {
    struct Descriptor: ~Copyable, Sendable {
        let fd: Int32
    }
}

extension Fixture {
    @Witness
    struct Poller: Sendable {
        let create: @Sendable () throws(Witness.Unimplemented.Error) -> Fixture.Descriptor
        let register: @Sendable (borrowing Fixture.Descriptor, Int32) throws(Witness.Unimplemented.Error) -> Int
        let poll:
            @Sendable (borrowing Fixture.Descriptor, inout [Int32]) throws(Witness.Unimplemented.Error)
                -> Int
        let close: @Sendable (consuming Fixture.Descriptor) -> Void
    }
}

extension Fixture {
    @Witness
    struct Initialized: Sendable {
        var fetch: @Sendable (_ id: Int) throws(Witness.Unimplemented.Error) -> String

        init(fetch: @escaping @Sendable (_ id: Int) throws(Witness.Unimplemented.Error) -> String) {
            self.fetch = fetch
        }
    }
}

extension Fixture {
    @Witness(.generator)
    struct Generator: Sendable {
        var generate: @Sendable () throws(Witness.Unimplemented.Error) -> Int
    }
}

extension Fixture {
    enum Failure: Witness.Unimplemented.Representable, Sendable, Equatable {
        case failed
        case notImplemented(Witness.Unimplemented.Error)

        static func unimplemented(_ error: Witness.Unimplemented.Error) -> Self {
            .notImplemented(error)
        }
    }
}

extension Fixture {
    @Witness
    struct Throwing: Sendable {
        // swift-linter:disable:next untyped throws
        // REASON: This fixture checks how @Witness handles an operation that throws untyped errors.
        var bareSync: @Sendable () throws -> Int
        // swift-linter:disable:next untyped throws
        // REASON: This fixture checks how @Witness handles an operation that throws untyped errors.
        var bareAsync: @Sendable (_ id: Int) async throws -> String
        var typedSync: @Sendable () throws(Fixture.Failure) -> Int
        var typedAsync: @Sendable (_ id: Int) async throws(Fixture.Failure) -> String
        var nonThrowing: @Sendable () -> Int
    }
}

extension Fixture {
    enum Leaf: Witness.Unimplemented.Representable, Sendable {
        case domainFailure
        case notImplemented(Witness.Unimplemented.Error)

        static func unimplemented(_ error: Witness.Unimplemented.Error) -> Self {
            .notImplemented(error)
        }
    }
}

extension Fixture {
    @Witness
    struct Unimplemented: Sendable {
        // swift-linter:disable:next untyped throws
        // REASON: This fixture checks how @Witness handles an operation that throws untyped errors.
        var untyped: @Sendable () throws -> Int
        var leafTyped: @Sendable () throws(Fixture.Leaf) -> Int
        var neverTyped: @Sendable () throws(Never) -> Int
        var nonThrowing: @Sendable () -> Int
    }
}

extension Fixture {
    @Witness
    struct Lifecycle: Sendable {
        var fetch: @Sendable () throws(Either<Async.Lifecycle.Error, Fixture.Leaf>) -> Int
    }
}

extension Fixture {
    @Witness
    struct Existential: Sendable {
        // swift-linter:disable:next untyped throws
        // REASON: This fixture checks how @Witness handles an operation that throws untyped errors.
        var implicitUntyped: @Sendable () throws -> Int
        // swift-linter:disable:next untyped throws
        // REASON: This fixture checks how @Witness handles each spelling of an untyped thrown error.
        var explicitAnySwiftError: @Sendable () throws(any Swift.Error) -> Int
        // swift-linter:disable:next untyped throws
        // REASON: This fixture checks how @Witness handles each spelling of an untyped thrown error.
        var explicitAnyError: @Sendable () throws(any Swift.Error) -> Int
        var explicitSwiftError: @Sendable () throws(Swift.Error) -> Int
        var explicitError: @Sendable () throws(Error) -> Int
    }
}

extension Fixture {
    @Witness
    struct Near: Sendable {
        var domainLeaf: @Sendable () throws(Fixture.Leaf) -> Int
        var lifecycleComposedLeaf: @Sendable () throws(Either<Async.Lifecycle.Error, Fixture.Leaf>) -> Int
    }
}

extension Fixture {
    @Witness
    struct Wrapped: Sendable {
        var create:
            // swift-linter:disable:next untyped throws
            // REASON: This fixture checks how @Witness handles each spelling of an untyped thrown error.
            @Sendable (_ request: Int) async throws(any Swift
                .Error) -> Int
    }
}

extension Fixture {
    @Witness
    struct Typed: Sendable {
        var create: @Sendable (_ request: Int) async throws(Fixture.Leaf) -> Int
    }
}

extension Fixture {
    @Witness
    struct Counted: Sendable {
        var count: @Sendable () throws(Witness.Unimplemented.Error) -> Int
        var fetch: @Sendable (_ id: Int) throws(Witness.Unimplemented.Error) -> String
    }
}

extension Fixture {
    enum Namespace {
    }
}

extension Fixture.Namespace {
    @Witness
    struct Client: Sendable {
        var fetch: @Sendable (_ id: Int) throws(Witness.Unimplemented.Error) -> String
    }
}

extension Fixture {
    @Witness
    struct Callback: Sendable {
        var onEvent: @Sendable (_ name: String) throws(Witness.Unimplemented.Error) -> Void
        var onClose: (@Sendable () -> Void)?
    }
}

extension Fixture {
    @Witness
    struct Nonsending: Sendable {
        var run:
            nonisolated(nonsending) @Sendable (_ id: Int) async throws(Witness.Unimplemented.Error) ->
                String
        var shutdown: nonisolated(nonsending) @Sendable () async -> Void
        var sync: @Sendable () throws(Witness.Unimplemented.Error) -> Int
    }
}

extension Fixture {
    @Witness
    struct Completion: Sendable {
        var onEvent: @Sendable (_ name: String) throws(Witness.Unimplemented.Error) -> Void
        var onComplete: (nonisolated(nonsending) @Sendable () async -> Void)?
    }
}

extension Fixture {
    @Witness
    struct Restricted: Sendable {
        package var restricted: @Sendable () -> Void
        var open: @Sendable () throws(Witness.Unimplemented.Error) -> Void
    }
}

extension Fixture.API: Witness.Key {
    static var liveValue: Fixture.API {
        Fixture.API(
            fetch: { id in "Live result for \(id)" },
            update: { _, _ in }
        )
    }

    static var testValue: Fixture.API {
        Fixture.API(
            fetch: { id in "Test result for \(id)" },
            update: { _, _ in }
        )
    }
}
