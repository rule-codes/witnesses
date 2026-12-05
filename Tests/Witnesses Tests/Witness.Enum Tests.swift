import Testing

@testable import Witnesses

extension Fixture {
    @Witness
    enum Call: Sendable {
        case load
        case save(path: String)
        case transform(input: Int, scale: Double)
    }
}

extension Fixture {
    @Witness
    enum Keyword: Sendable {
        case `default`
        case `return`(value: String)
    }
}

extension Witness.Test {
    @Suite
    struct `Enum` {
        @Suite struct Unit {}
    }
}

extension Witness.Test.Enum.Unit {
    @Test
    func `Computed property extracts Void for parameterless case`() {
        let action = Fixture.Call.load
        #expect(action.load != nil)
        #expect(action.save == nil)
    }

    @Test
    func `Computed property extracts single associated value`() {
        let action = Fixture.Call.save(path: "/tmp")
        #expect(action.save == "/tmp")
        #expect(action.load == nil)
        #expect(action.transform == nil)
    }

    @Test
    func `Computed property extracts multi-param tuple`() {
        let action = Fixture.Call.transform(input: 1, scale: 2.0)
        if let t = action.transform {
            #expect(t.input == 1)
            #expect(t.scale == 2.0)
        } else {
            Issue.record("Expected .transform")
        }
    }

    @Test
    func `Case discriminant matches`() {
        #expect(Fixture.Call.load.case == .load)
        #expect(Fixture.Call.save(path: "x").case == .save)
        #expect(Fixture.Call.transform(input: 0, scale: 0).case == .transform)
    }

    @Test
    func `Case count and ordinal`() {
        #expect(Fixture.Call.Case.count.rawValue == 3)
        #expect(Fixture.Call.Case.load.ordinal.rawValue == 0)
        #expect(Fixture.Call.Case.save.ordinal.rawValue == 1)
        #expect(Fixture.Call.Case.transform.ordinal.rawValue == 2)
    }

    @Test
    func `Case init from ordinal`() throws {
        let c0 = try Fixture.Call.Case(_unchecked: (), ordinal: .init(0))
        let c1 = try Fixture.Call.Case(_unchecked: (), ordinal: .init(1))
        let c2 = try Fixture.Call.Case(_unchecked: (), ordinal: .init(2))
        #expect(c0 == .load)
        #expect(c1 == .save)
        #expect(c2 == .transform)
    }

    @Test
    func `is prism check`() {
        #expect(Fixture.Call.prisms.load ~= Fixture.Call.load)
        #expect(!(Fixture.Call.prisms.load ~= Fixture.Call.save(path: "x")))
        #expect(Fixture.Call.prisms.save ~= Fixture.Call.save(path: "x"))
    }

    @Test
    func `Subscript prism extraction`() {
        let action = Fixture.Call.save(path: "/home")
        #expect(action[dynamicMember: \.save] == "/home")
        #expect(action[dynamicMember: \.load] == nil)
    }

    @Test
    func `Modify via prism`() {
        var action = Fixture.Call.save(path: "/old")
        action.modify(\.save) { $0 = "/new" }
        #expect(action.save == "/new")
    }

    @Test
    func `Keyword case names compile and work`() {
        let d = Fixture.Keyword.default
        #expect(d.`default` != nil)
        #expect(d.`return` == nil)

        let r = Fixture.Keyword.return(value: "hello")
        #expect(r.`return` == "hello")
        #expect(r.`default` == nil)
    }
}
