import Testing

@testable import Witnesses

extension Witness.Context {
    @Suite
    struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
        @Suite(.serialized) struct Performance {}
    }
}

extension Witness.Context.Test.Unit {
    @Test
    func `Context scoped override`() async throws {

        let defaultAPI = Witness.Context.current[Fixture.API.self]
        let defaultResult = try await defaultAPI.fetch(id: 1)
        #expect(defaultResult == "Live result for 1")

        try await Witness.Context.with { values in
            values[Fixture.API.self] = Fixture.API(
                fetch: { id in "Scoped result for \(id)" },
                update: { _, _ in }
            )
        } operation: {
            let scopedAPI = Witness.Context.current[Fixture.API.self]
            let scopedResult = try await scopedAPI.fetch(id: 1)
            #expect(scopedResult == "Scoped result for 1")
        }

        let afterAPI = Witness.Context.current[Fixture.API.self]
        let afterResult = try await afterAPI.fetch(id: 1)
        #expect(afterResult == "Live result for 1")
    }

    @Test
    func `Test context provides testValue`() async throws {
        try await Witness.Context.with(mode: .test) {

            let api = Witness.Context[Fixture.API.self]
            let result = try await api.fetch(id: 1)
            #expect(result == "Test result for 1")
        }
    }

    @Test
    func `Current returns default values outside scope`() async throws {
        let api = Witness.Context.current[Fixture.API.self]
        let result = try await api.fetch(id: 1)
        #expect(result == "Live result for 1")
    }

    @Test
    func `withValue resolves noncopyable from current context`() {
        let id = Witness.Context.peek(Fixture.Unique.Provider.self) { value in
            value.id
        }
        #expect(id == 1)
    }

    @Test
    func `withValue respects test mode`() {
        Witness.Context.with(mode: .test) {
            let id = Witness.Context.peek(Fixture.Unique.Provider.self) { value in
                value.id
            }
            #expect(id == 99)
        }
    }

    @Test
    func `withValue respects preview mode`() {
        Witness.Context.with(mode: .preview) {
            let id = Witness.Context.peek(Fixture.Unique.Provider.self) { value in
                value.id
            }
            #expect(id == 50)
        }
    }

    @Test
    func `Resolution stack accepts a noncopyable nonescapable witness value`() {
        let result = Witness.Resolution.Stack.push(
            Fixture.Scoped.Provider.self,
            mode: .live
        ) {
            .success(Witness.Resolution.Stack.current)
        }

        switch result {
        case .success(let stack):
            #expect(stack.keys.count == 1)

        case .failure(let error):
            Issue.record("Expected a pushed resolution stack, got \(error)")
        }
    }

    @Test
    func `Copyable Context subscript still works`() async throws {
        let api = Witness.Context[Fixture.API.self]
        let result = try await api.fetch(id: 1)
        #expect(result == "Live result for 1")
    }

    @Test
    func `Copyable Context value still works`() async throws {
        let result = Witness.Context.value(Fixture.API.self)
        switch result {
        case .success(let api):
            let fetchResult = try await api.fetch(id: 1)
            #expect(fetchResult == "Live result for 1")

        case .failure:
            Issue.record("Expected success")
        }
    }
}

extension Witness.Context.Test.`Edge Case` {
    @Test
    func `Nested scopes override correctly`() async throws {
        try await Witness.Context.with { values in
            values[Fixture.API.self] = Fixture.API(
                fetch: { _ in "Outer" },
                update: { _, _ in }
            )
        } operation: {
            let outer = Witness.Context.current[Fixture.API.self]
            let outerResult = try await outer.fetch(id: 1)
            #expect(outerResult == "Outer")

            try await Witness.Context.with { values in
                values[Fixture.API.self] = Fixture.API(
                    fetch: { _ in "Inner" },
                    update: { _, _ in }
                )
            } operation: {
                let inner = Witness.Context.current[Fixture.API.self]
                let innerResult = try await inner.fetch(id: 1)
                #expect(innerResult == "Inner")
            }

            let afterInner = Witness.Context.current[Fixture.API.self]
            let afterInnerResult = try await afterInner.fetch(id: 1)
            #expect(afterInnerResult == "Outer")
        }
    }

    @Test
    func `Empty modification preserves values`() async throws {
        try await Witness.Context.with { _ in

        } operation: {
            let api = Witness.Context.current[Fixture.API.self]
            let result = try await api.fetch(id: 1)
            #expect(result == "Live result for 1")
        }
    }

    @Test
    func `Test context with additional overrides`() async throws {
        try await Witness.Context.with(mode: .test) { values in
            values[Fixture.API.self] = Fixture.API(
                fetch: { _ in "Custom in test" },
                update: { _, _ in }
            )
        } operation: {
            let api = Witness.Context.current[Fixture.API.self]
            let result = try await api.fetch(id: 1)
            #expect(result == "Custom in test")
        }
    }
}

extension Witness.Context.Test.Unit {
    @Test
    func `Values read through current respect test mode`() async throws {
        try await Witness.Context.with(mode: .test) {
            let api = Witness.Context.current[Fixture.API.self]
            let result = try await api.fetch(id: 1)
            #expect(result == "Test result for 1")
        }
    }

    @Test
    func `A prepared value resolves through the context`() async throws {
        let prepared = Fixture.API(
            fetch: { id in "Prepared result for \(id)" },
            update: { _, _ in }
        )

        try await Witness.Preparation.with({ store in
            store.set(Fixture.API.self, value: prepared)
        }) {
            let subscripted = try await Witness.Context[Fixture.API.self].fetch(id: 1)
            #expect(subscripted == "Prepared result for 1")

            let current = try await Witness.Context.current[Fixture.API.self].fetch(id: 2)
            #expect(current == "Prepared result for 2")
        }
    }

    @Test
    func `A scoped override wins over a prepared value`() async throws {
        let prepared = Fixture.API(
            fetch: { _ in "Prepared" },
            update: { _, _ in }
        )

        try await Witness.Preparation.with({ store in
            store.set(Fixture.API.self, value: prepared)
        }) {
            try await Witness.Context.with { values in
                values[Fixture.API.self] = Fixture.API(
                    fetch: { _ in "Scoped" },
                    update: { _, _ in }
                )
            } operation: {
                let result = try await Witness.Context[Fixture.API.self].fetch(id: 1)
                #expect(result == "Scoped")
            }
        }
    }

    @Test
    func `The nonescapable withValue overload reads the default, not a scope override`() {
        Witness.Context.with { values in
            values.set(Fixture.Unique.Provider.self, Fixture.Unique(id: 42))
        } operation: {
            let overridden = Witness.Context.peek(Fixture.Unique.Provider.self) { $0.id }
            let generic = Witness.Context.identifier(of: Fixture.Unique.Provider.self)
            #expect(overridden == 42)
            #expect(generic == 1)
        }
    }
}

extension Witness.Context {
    protocol Identified: ~Copyable, ~Escapable {
        var id: Int { get }
    }

    static func identifier<K: Witness.Key>(of key: K.Type) -> Int
    where K.Value: Identified & ~Copyable & ~Escapable {
        Witness.Context.peek(key) { $0.id }
    }
}

extension Fixture.Unique: Witness.Context.Identified {}

extension Witness.Context.Test.Integration {
    @Test
    func `Synchronous with operation works`() throws {
        let result = Witness.Context.with { values in
            values[Fixture.API.self] = Fixture.API(
                fetch: { _ in "Sync" },
                update: { _, _ in }
            )
        } operation: {
            "completed"
        }
        #expect(result == "completed")
    }

    @Test
    func `Async operation preserves context across await`() async throws {
        try await Witness.Context.with { values in
            values[Fixture.API.self] = Fixture.API(
                fetch: { _ in "Async context" },
                update: { _, _ in }
            )
        } operation: {

            let api1 = Witness.Context.current[Fixture.API.self]
            let result1 = try await api1.fetch(id: 1)
            #expect(result1 == "Async context")

            // swift-linter:disable:next task sleep
            // REASON: The test needs a suspension point, to check that the scope's values survive it; it waits for no other work.
            await Task.yield()

            let api2 = Witness.Context.current[Fixture.API.self]
            let result2 = try await api2.fetch(id: 2)
            #expect(result2 == "Async context")
        }
    }

    @Test
    func `Context scope with noncopyable override via set`() {
        Witness.Context.with { values in
            values.set(Fixture.Unique.Provider.self, Fixture.Unique(id: 42))
        } operation: {
            let id = Witness.Context.peek(Fixture.Unique.Provider.self) { value in
                value.id
            }
            #expect(id == 42)
        }
    }

    @Test
    func `Nested context scopes with noncopyable override`() {
        Witness.Context.with { values in
            values.set(Fixture.Unique.Provider.self, Fixture.Unique(id: 10))
        } operation: {
            let outer = Witness.Context.peek(Fixture.Unique.Provider.self) { $0.id }
            #expect(outer == 10)

            Witness.Context.with { values in
                values.set(Fixture.Unique.Provider.self, Fixture.Unique(id: 20))
            } operation: {
                let inner = Witness.Context.peek(Fixture.Unique.Provider.self) { $0.id }
                #expect(inner == 20)
            }

            let restored = Witness.Context.peek(Fixture.Unique.Provider.self) { $0.id }
            #expect(restored == 10)
        }
    }

    @Test
    func `Test mode with noncopyable key resolves testValue`() {
        Witness.Context.with(mode: .test) {
            let id = Witness.Context.peek(Fixture.Unique.Provider.self) { $0.id }
            #expect(id == 99)
        }
    }

    @Test
    func `Preview mode with noncopyable key resolves previewValue`() {
        Witness.Context.with(mode: .preview) {
            let id = Witness.Context.peek(Fixture.Unique.Provider.self) { $0.id }
            #expect(id == 50)
        }
    }

    @Test
    func `Mode override combined with explicit set`() {
        Witness.Context.with(mode: .test) { values in
            values.set(Fixture.Unique.Provider.self, Fixture.Unique(id: 42))
        } operation: {
            let id = Witness.Context.peek(Fixture.Unique.Provider.self) { $0.id }
            #expect(id == 42)
        }
    }

    @Test
    func `Copyable and noncopyable keys coexist in same context`() async throws {
        try await Witness.Context.with { values in
            values[Fixture.API.self] = Fixture.API(
                fetch: { id in "Custom \(id)" },
                update: { _, _ in }
            )
            values.set(Fixture.Unique.Provider.self, Fixture.Unique(id: 42))
        } operation: {

            let api = Witness.Context[Fixture.API.self]
            let fetchResult = try await api.fetch(id: 1)
            #expect(fetchResult == "Custom 1")

            let handleId = Witness.Context.peek(Fixture.Unique.Provider.self) { $0.id }
            #expect(handleId == 42)
        }
    }
}

extension Witness.Context.Test.Performance {
    @Test
    func `Scoped override overhead`() {

        for _ in 0..<10 {
            _ = Witness.Context.with { _ in
            } operation: {
                42
            }
        }

        for _ in 0..<100 {
            _ = Witness.Context.with { _ in
            } operation: {
                42
            }
        }
    }

    @Test
    func `Current access`() {

        for _ in 0..<100 {
            _ = Witness.Context.current[Fixture.API.self]
        }

        for _ in 0..<1000 {
            _ = Witness.Context.current[Fixture.API.self]
        }
    }

    @Test
    func `Context withValue noncopyable`() {

        for _ in 0..<100 {
            Witness.Context.peek(Fixture.Unique.Provider.self) { _ in }
        }

        for _ in 0..<1000 {
            Witness.Context.peek(Fixture.Unique.Provider.self) { _ in }
        }
    }
}
