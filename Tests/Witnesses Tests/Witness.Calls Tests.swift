import Testing

@testable import Witnesses

extension Witness.Test.Unit {
    @Test
    func `Witness with an operation literally named count expands and compiles`() {

        let api = Fixture.Counted.unimplemented()

        #expect(throws: Witness.Unimplemented.Error.self) {
            _ = try api.count()
        }
        #expect(throws: Witness.Unimplemented.Error.self) {
            _ = try api.fetch(id: 1)
        }
    }

    @Test
    func `Outer Calls enum keeps the operation's exact name`() {
        let action = Fixture.Counted.Calls.count
        #expect(action.case == .count_)
    }

    @Test
    func `Case enum count protocol requirement is unaffected by the colliding operation`() {

        #expect(Fixture.Counted.Calls.Case.count.rawValue == 2)
    }

    @Test
    func `Case discriminant round-trips through ordinal for the colliding case`() {
        let countOrdinal = Fixture.Counted.Calls.Case.count_.ordinal
        let roundTripped = Fixture.Counted.Calls.Case(_unchecked: (), ordinal: countOrdinal)
        #expect(roundTripped == .count_)
    }

    @Test
    func `Non-colliding case discriminant is untouched`() {
        let action = Fixture.Counted.Calls.fetch(id: 1)
        #expect(action.case == .fetch)
    }
}

extension Fixture {
    enum Shadowing {
        enum Void {}

        @Witness
        struct Client: Sendable {
            var void: @Sendable () throws(Witness.Unimplemented.Error) -> Int
            var other: @Sendable () throws(Witness.Unimplemented.Error) -> Int
        }
    }
}

extension Witness.Test.Unit {
    @Test
    func `Witness nested in a scope that declares its own Void expands and compiles`() {
        let ordinal = Fixture.Shadowing.Client.Calls.Case.void.ordinal
        let roundTripped = Fixture.Shadowing.Client.Calls.Case(_unchecked: (), ordinal: ordinal)
        #expect(roundTripped == .void)
        #expect(Fixture.Shadowing.Client.Calls.Case.count.rawValue == 2)
    }
}
