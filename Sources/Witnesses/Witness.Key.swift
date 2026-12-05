public import Dependency
import Witness

extension Witness {

    public protocol Key<Value>: Dependency.Key, __WitnessKeyTest
    where Value: ~Copyable & ~Escapable {

        static var liveValue: Value { get }
    }
}

extension Witness.Key where Value: Copyable & Escapable {

    @inlinable
    public static var previewValue: Value { liveValue }

    @inlinable
    public static var testValue: Value { previewValue }
}

extension Witness.Key where Value: ~Copyable & ~Escapable {

    public typealias Test = __WitnessKeyTest
}
