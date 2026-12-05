import Witness

public protocol __WitnessKeyTest<Value>: Sendable {

    associatedtype Value: ~Copyable & ~Escapable & Sendable = Self

    static var testValue: Value { get }

    static var previewValue: Value { get }
}

extension __WitnessKeyTest where Value: Copyable & Escapable {

    @inlinable
    // swift-linter:disable:next compound identifier
    // REASON: The default witness of this protocol's own requirement, named beside `liveValue` and `testValue`, which `Dependency.Key` fixes for every key in the fleet.
    public static var previewValue: Value { testValue }
}
