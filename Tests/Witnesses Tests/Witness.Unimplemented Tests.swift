import Async_Lifecycle
import Either
import Synchronization
import Testing

@testable import Witnesses

extension Witness.Unimplemented {
    @Suite
    struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
        @Suite(.serialized) struct Performance {}
    }
}

extension Witness.Unimplemented.Test.Unit {
    @Test
    func `Macro-generated unimplemented throws on invocation`() async throws {
        let api = Fixture.API.unimplemented()

        await #expect(throws: Witness.Unimplemented.Error.self) {
            _ = try await api.fetch(id: 1)
        }

        await #expect(throws: Witness.Unimplemented.Error.self) {
            try await api.update(id: 1, value: "test")
        }
    }

    @Test
    func `Macro-generated unimplemented error contains correct info`() async throws {
        let api = Fixture.API.unimplemented()

        do throws(Witness.Unimplemented.Error) {
            _ = try await api.fetch(id: 1)
            Issue.record("Expected error to be thrown")
        } catch {
            #expect(error.witness == "API")
            #expect(error.operation == "fetch(id:)")
        }
    }

    @Test
    func `Unimplemented witness can be partially overridden`() async throws {
        var api = Fixture.API.unimplemented()

        api.fetch = { id in "Mocked result for \(id)" }

        let result = try await api.fetch(id: 42)
        #expect(result == "Mocked result for 42")

        await #expect(throws: Witness.Unimplemented.Error.self) {
            try await api.update(id: 1, value: "test")
        }
    }
}

extension Witness.Unimplemented.Test.`Edge Case` {
    @Test
    func `Multiple unimplemented calls have independent locations`() async throws {
        let api1 = Fixture.API.unimplemented()
        let api2 = Fixture.API.unimplemented()

        do throws(Witness.Unimplemented.Error) {
            _ = try await api1.fetch(id: 1)
        } catch {
            let error1 = error
            do throws(Witness.Unimplemented.Error) {
                _ = try await api2.fetch(id: 1)
            } catch {
                let error2 = error

                #expect(error1.witness == error2.witness)
                #expect(error1.operation == error2.operation)

            }
        }
    }

    @Test
    func `Override then call non-overridden operation`() async throws {
        var api = Fixture.API.unimplemented()
        api.fetch = { _ in "overridden" }

        let result = try await api.fetch(id: 1)
        #expect(result == "overridden")

        await #expect(throws: Witness.Unimplemented.Error.self) {
            try await api.update(id: 1, value: "test")
        }
    }
}

extension Witness.Unimplemented.Test.Unit {
    @Test
    func `Noncopyable driver unimplemented throws for throwing closures`() throws {
        let driver = Fixture.Poller.unimplemented()

        #expect(throws: Witness.Unimplemented.Error.self) {
            _ = try driver.create()
        }
        #expect(throws: Witness.Unimplemented.Error.self) {
            _ = try driver.register(Fixture.Descriptor(fd: 1), 42)
        }
    }

    @Test
    func `Noncopyable driver Calls omits owned params`() {

        let action = Fixture.Poller.Calls.register(42)
        if case .register(let descriptor) = action {
            #expect(descriptor == 42)
        } else {
            Issue.record("Expected .register")
        }

        let closeCalls = Fixture.Poller.Calls.close
        #expect(closeCalls.case == .close)

        let pollCalls = Fixture.Poller.Calls.poll
        #expect(pollCalls.case == .poll)

        let createCalls = Fixture.Poller.Calls.create
        #expect(createCalls.case == .create)
    }

    @Test
    func `Noncopyable driver Result carries actual return types`() throws {
        let handle = Fixture.Descriptor(fd: 42)
        let result = Fixture.Poller.Result.create(
            Swift.Result<Fixture.Descriptor, Witness.Unimplemented.Error>
                .success(handle)
        )
        switch consume result {
        case .create(.success(let h)):
            #expect(h.fd == 42)

        default:
            Issue.record("Expected .create(.success)")
        }
    }

    @Test
    func `Noncopyable driver Observe after works with borrowing`() throws {
        let log = Synchronization.Mutex<[String]>([])

        let base = Fixture.Poller(
            create: { Fixture.Descriptor(fd: 55) },
            register: { _, descriptor in Int(descriptor) },
            poll: { handle, buffer in
                buffer.append(handle.fd)
                return 1
            },
            close: { handle in
                log.withLock { $0.append("closed fd=\(handle.fd)") }
            }
        )

        let observed = base.observe.after { outcome in
            log.withLock { $0.append("after:\(outcome.action.case)") }
        }

        let h = try observed.create()
        #expect(h.fd == 55)
        let regResult = try observed.register(h, 42)
        #expect(regResult == 42)
        var buffer: [Int32] = []
        _ = try observed.poll(h, &buffer)
        observed.close(consume h)

        let entries = log.withLock { $0 }
        #expect(entries.contains("after:create"))
        #expect(entries.contains("after:register"))
        #expect(entries.contains("after:poll"))
        #expect(entries.contains("after:close"))
        #expect(entries.contains("closed fd=55"))
    }

    @Test
    func `Noncopyable driver Observe forwards ownership correctly`() throws {
        let log = Synchronization.Mutex<[String]>([])

        let base = Fixture.Poller(
            create: { Fixture.Descriptor(fd: 100) },
            register: { _, descriptor in
                return Int(descriptor)
            },
            poll: { handle, buffer in
                buffer.append(handle.fd)
                return 1
            },
            close: { handle in
                log.withLock { $0.append("closed fd=\(handle.fd)") }
            }
        )

        let observed = base.observe.before { action in
            log.withLock { $0.append("before:\(action.case)") }
        }

        let h = try observed.create()
        #expect(h.fd == 100)
        let regResult = try observed.register(h, 42)
        #expect(regResult == 42)
        var buffer: [Int32] = []
        _ = try observed.poll(h, &buffer)
        #expect(buffer == [100])
        observed.close(consume h)

        let entries = log.withLock { $0 }
        #expect(entries.contains("before:create"))
        #expect(entries.contains("before:register"))
        #expect(entries.contains("before:poll"))
        #expect(entries.contains("before:close"))
        #expect(entries.contains("closed fd=100"))
    }
}

extension Witness.Unimplemented.Test.Unit {
    @Test
    func `Optional closure unimplemented produces nil`() {
        let api = Fixture.Callback.unimplemented()
        #expect(api.onClose == nil)

        #expect(throws: Witness.Unimplemented.Error.self) {
            try api.onEvent(name: "test")
        }
    }

    @Test
    func `Optional closure can be set on unimplemented instance`() {
        let called = Synchronization.Mutex(false)
        var api = Fixture.Callback.unimplemented()
        api.onClose = { called.withLock { $0 = true } }
        api.onClose?()
        #expect(called.withLock { $0 })
    }

    @Test
    func `Optional closure init defaults to nil`() {
        let api = Fixture.Callback(
            onEvent: { _ in }
        )
        #expect(api.onClose == nil)
    }

    @Test
    func `Optional closure observe before passes nil through`() throws(Witness.Unimplemented.Error) {
        let log = Synchronization.Mutex<[String]>([])
        let base = Fixture.Callback(
            onEvent: { _ in },
            onClose: nil
        )
        let observed = base.observe.before { action in
            log.withLock { $0.append("before:\(action.case)") }
        }

        #expect(observed.onClose == nil)

        try observed.onEvent(name: "test")
        let entries = log.withLock { $0 }
        #expect(entries == ["before:onEvent"])
    }

    @Test
    func `Optional closure observe wraps non-nil closure`() {
        let log = Synchronization.Mutex<[String]>([])
        let closeCalled = Synchronization.Mutex(false)
        let base = Fixture.Callback(
            onEvent: { _ in },
            onClose: { closeCalled.withLock { $0 = true } }
        )
        let observed = base.observe.before { action in
            log.withLock { $0.append("before:\(action.case)") }
        }

        observed.onClose?()
        #expect(closeCalled.withLock { $0 })
        let entries = log.withLock { $0 }
        #expect(entries == ["before:onClose"])
    }

    @Test
    func `Optional closure observe after wraps non-nil closure`() {
        let log = Synchronization.Mutex<[String]>([])
        let closeCalled = Synchronization.Mutex(false)
        let base = Fixture.Callback(
            onEvent: { _ in },
            onClose: { closeCalled.withLock { $0 = true } }
        )
        let observed = base.observe.after { outcome in
            log.withLock { $0.append("after:\(outcome.action.case)") }
        }
        observed.onClose?()
        #expect(closeCalled.withLock { $0 })
        let entries = log.withLock { $0 }
        #expect(entries == ["after:onClose"])
    }
}

extension Witness.Unimplemented.Test.Unit {
    @Test
    func `Restricted access struct compiles and works`() {

        let api = Fixture.Restricted.unimplemented()

        #expect(throws: Witness.Unimplemented.Error.self) {
            try api.open()
        }
    }
}

extension Witness.Unimplemented.Test.Unit {
    @Test
    func `Nonsending witness unimplemented compiles and throws`() async throws {
        let api = Fixture.Nonsending.unimplemented()

        await #expect(throws: Witness.Unimplemented.Error.self) {
            _ = try await api.run(id: 1)
        }

        #expect(throws: Witness.Unimplemented.Error.self) {
            _ = try api.sync()
        }
    }

    @Test
    func `Nonsending witness direct construction and invocation`() async throws {
        let api = Fixture.Nonsending(
            run: { id in "result-\(id)" },
            shutdown: {},
            sync: { 42 }
        )

        let result = try await api.run(id: 5)
        #expect(result == "result-5")

        let syncResult = try api.sync()
        #expect(syncResult == 42)
    }

    @Test
    func `Nonsending witness observe before passes through nonsending closures`() async throws {
        let log = Synchronization.Mutex<[String]>([])
        let base = Fixture.Nonsending(
            run: { id in "result-\(id)" },
            shutdown: {},
            sync: { 42 }
        )
        let observed = base.observe.before { action in
            log.withLock { $0.append("before:\(action.case)") }
        }

        let syncResult = try observed.sync()
        #expect(syncResult == 42)

        let entries = log.withLock { $0 }
        #expect(entries == ["before:sync"])
    }

    @Test
    func `Optional nonsending closure unimplemented produces nil`() {
        let api = Fixture.Completion.unimplemented()
        #expect(api.onComplete == nil)

        #expect(throws: Witness.Unimplemented.Error.self) {
            try api.onEvent(name: "test")
        }
    }

    @Test
    func `Optional nonsending closure can be set and invoked`() async {
        var api = Fixture.Completion.unimplemented()
        let called = Synchronization.Mutex(false)
        api.onComplete = { called.withLock { $0 = true } }
        await api.onComplete?()
        #expect(called.withLock { $0 })
    }

    @Test
    func `Optional nonsending observe passes through`() async throws(Witness.Unimplemented.Error) {
        let log = Synchronization.Mutex<[String]>([])
        let completeCalled = Synchronization.Mutex(false)
        let base = Fixture.Completion(
            onEvent: { _ in },
            onComplete: { completeCalled.withLock { $0 = true } }
        )
        let observed = base.observe.before { action in
            log.withLock { $0.append("before:\(action.case)") }
        }

        await observed.onComplete?()
        #expect(completeCalled.withLock { $0 })

        try observed.onEvent(name: "test")
        let entries = log.withLock { $0 }
        #expect(entries == ["before:onEvent"])
    }
}

extension Witness.Unimplemented.Test.Unit {
    @Test
    func `Observe after receives outcome on success`() async throws {
        let log = Synchronization.Mutex<[String]>([])
        let base = Fixture.API(
            fetch: { id in "result-\(id)" },
            update: { _, _ in }
        )
        let observed = base.observe.after { outcome in
            log.withLock { $0.append("after:\(outcome.action.case)") }
        }
        let result = try await observed.fetch(id: 1)
        #expect(result == "result-1")
        let entries = log.withLock { $0 }
        #expect(entries == ["after:fetch"])
    }

    @Test
    func `Observe after receives outcome on failure`() async throws {
        let log = Synchronization.Mutex<[String]>([])
        let base = Fixture.API.unimplemented()
        let observed = base.observe.after { outcome in
            log.withLock { $0.append("after:\(outcome.action.case)") }
        }
        await #expect(throws: Witness.Unimplemented.Error.self) {
            _ = try await observed.fetch(id: 1)
        }
        let entries = log.withLock { $0 }
        #expect(entries == ["after:fetch"])
    }

    @Test
    func `Observe both receives before and after`() async throws {
        let log = Synchronization.Mutex<[String]>([])
        let base = Fixture.API(
            fetch: { id in "result-\(id)" },
            update: { _, _ in }
        )
        let observed = base.observe(
            { action in log.withLock { $0.append("before:\(action.case)") } },
            after: { outcome in log.withLock { $0.append("after:\(outcome.action.case)") } }
        )
        let result = try await observed.fetch(id: 1)
        #expect(result == "result-1")
        let entries = log.withLock { $0 }
        #expect(entries == ["before:fetch", "after:fetch"])
    }
}

extension Witness.Unimplemented.Test.Unit {
    @Test
    func `Fixture.Initialized compiles and works with custom init`() throws {
        let api = Fixture.Initialized(fetch: { id in "custom-\(id)" })
        let result = try api.fetch(id: 1)
        #expect(result == "custom-1")
    }

    @Test
    func `Fixture.Initialized unimplemented works`() {
        let api = Fixture.Initialized.unimplemented()
        #expect(throws: Witness.Unimplemented.Error.self) {
            _ = try api.fetch(id: 1)
        }
    }
}

extension Witness.Unimplemented.Test.Unit {
    @Test
    func `Generated convenience method preserves typed throws`() async {
        let api = Fixture.API.unimplemented()

        do throws(Witness.Unimplemented.Error) {
            _ = try await api.fetch(id: 1)
        } catch {

            let _: Witness.Unimplemented.Error = error
            #expect(error.witness == "API")
        }
    }
}

extension Witness.Unimplemented.Test.Unit {
    @Test
    func `Untyped throwing operation throws Witness Unimplemented Error`() {
        let api = Fixture.Unimplemented.unimplemented()

        #expect(throws: Witness.Unimplemented.Error.self) {
            _ = try api.untyped()
        }
    }

    @Test
    func `Leaf-typed throwing operation throws instead of crashing`() {
        let api = Fixture.Unimplemented.unimplemented()

        do throws(Fixture.Leaf) {
            _ = try api.leafTyped()
            Issue.record("Expected leafTyped to throw")
        } catch {
            guard case .notImplemented(let inner) = error else {
                Issue.record("Expected .notImplemented(_), got \(error)")
                return
            }
            #expect(inner.witness == "Unimplemented")
            #expect(inner.operation == "leafTyped()")
        }
    }

    @Test
    func `Unimplemented failure message names the operation for untyped and leaf-typed`() {
        let api = Fixture.Unimplemented.unimplemented()

        let untypedError = #expect(throws: Witness.Unimplemented.Error.self) {
            _ = try api.untyped()
        }
        #expect(untypedError.map { String(describing: $0).contains("untyped()") } == true)

        do throws(Fixture.Leaf) {
            _ = try api.leafTyped()
            Issue.record("Expected leafTyped to throw")
        } catch {
            #expect(String(describing: error).contains("leafTyped()"))
        }
    }

    @Test
    func `Never-typed operation is overridable and never needs to throw`() {
        var api = Fixture.Unimplemented.unimplemented()
        api.neverTyped = { 7 }
        #expect(api.neverTyped() == 7)
    }

    @Test
    func `Non-throwing operation is overridable`() {
        var api = Fixture.Unimplemented.unimplemented()
        api.nonThrowing = { 42 }
        #expect(api.nonThrowing() == 42)
    }
}

extension Witness.Unimplemented.Test.Unit {
    @Test
    func `Every untyped existential spelling throws Witness Unimplemented Error directly`() {
        let api = Fixture.Existential.unimplemented()

        #expect(throws: Witness.Unimplemented.Error.self) {
            _ = try api.implicitUntyped()
        }
        #expect(throws: Witness.Unimplemented.Error.self) {
            _ = try api.explicitAnySwiftError()
        }
        #expect(throws: Witness.Unimplemented.Error.self) {
            _ = try api.explicitAnyError()
        }
        #expect(throws: Witness.Unimplemented.Error.self) {
            _ = try api.explicitSwiftError()
        }
        #expect(throws: Witness.Unimplemented.Error.self) {
            _ = try api.explicitError()
        }
    }
}

extension Witness.Unimplemented.Test.Unit {
    @Test
    func `Genuinely typed domain leaf error still routes through Representable`() {
        let api = Fixture.Near.unimplemented()

        do throws(Fixture.Leaf) {
            _ = try api.domainLeaf()
            Issue.record("Expected domainLeaf to throw")
        } catch {
            guard case .notImplemented(let inner) = error else {
                Issue.record("Expected .notImplemented(_), got \(error)")
                return
            }
            #expect(inner.witness == "Near")
            #expect(inner.operation == "domainLeaf()")
        }
    }

    @Test
    func `Genuinely typed lifecycle-composed leaf error still routes through Representable`() {
        let api = Fixture.Near.unimplemented()

        do throws(Either<Async.Lifecycle.Error, Fixture.Leaf>) {
            _ = try api.lifecycleComposedLeaf()
            Issue.record("Expected lifecycleComposedLeaf to throw")
        } catch {
            guard case .right(.notImplemented(let inner)) = error else {
                Issue.record("Expected .right(.notImplemented(_)), got \(error)")
                return
            }
            #expect(inner.witness == "Near")
            #expect(inner.operation == "lifecycleComposedLeaf()")
        }
    }
}

extension Witness.Unimplemented.Test.Unit {
    @Test
    func `Line-wrapped untyped existential throws Witness Unimplemented Error directly`() async {
        let api = Fixture.Wrapped.unimplemented()

        await #expect(throws: Witness.Unimplemented.Error.self) {
            _ = try await api.create(0)
        }
    }

    @Test
    func `Line-wrapped typed leaf error still routes through Representable`() async {
        let api = Fixture.Typed.unimplemented()

        do throws(Fixture.Leaf) {
            _ = try await api.create(0)
            Issue.record("Expected create to throw")
        } catch {
            guard case .notImplemented(let inner) = error else {
                Issue.record("Expected .notImplemented(_), got \(error)")
                return
            }
            #expect(inner.witness == "Typed")
            #expect(inner.operation == "create(request:)")
        }
    }
}

extension Witness.Unimplemented.Test.Unit {
    @Test
    func `Lifecycle-composed operation throws right notImplemented instead of crashing`() {
        let api = Fixture.Lifecycle.unimplemented()

        do throws(Either<Async.Lifecycle.Error, Fixture.Leaf>) {
            _ = try api.fetch()
            Issue.record("Expected fetch to throw")
        } catch {
            guard case .right(.notImplemented(let inner)) = error else {
                Issue.record("Expected .right(.notImplemented(_)), got \(error)")
                return
            }
            #expect(inner.witness == "Lifecycle")
            #expect(inner.operation == "fetch()")
        }
    }
}

extension Witness.Unimplemented.Test.Unit {
    @Test
    func `Nested witness struct compiles and works`() throws {
        let client = Fixture.Namespace.Client.unimplemented()
        #expect(throws: Witness.Unimplemented.Error.self) {
            _ = try client.fetch(id: 1)
        }

        let observed = Fixture.Namespace.Client(fetch: { id in "nested-\(id)" })
            .observe.before { _ in }
        let result = try observed.fetch(id: 1)
        #expect(result == "nested-1")
    }
}

extension Witness.Unimplemented.Test.Integration {
    @Test
    func `Unimplemented in context scope`() async throws {
        await Witness.Context.with { values in
            values[Fixture.API.self] = .unimplemented()
        } operation: {
            let api = Witness.Context.current[Fixture.API.self]
            await #expect(throws: Witness.Unimplemented.Error.self) {
                _ = try await api.fetch(id: 1)
            }
        }
    }

    @Test
    func `Partially overridden unimplemented in context`() async throws {
        var unimpl = Fixture.API.unimplemented()
        unimpl.fetch = { id in "Context mocked \(id)" }

        try await Witness.Context.with { values in
            values[Fixture.API.self] = unimpl
        } operation: {
            let api = Witness.Context.current[Fixture.API.self]

            let result = try await api.fetch(id: 5)
            #expect(result == "Context mocked 5")

            await #expect(throws: Witness.Unimplemented.Error.self) {
                try await api.update(id: 1, value: "test")
            }
        }
    }
}
