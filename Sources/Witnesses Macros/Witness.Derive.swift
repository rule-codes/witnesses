public import Witness

extension Witness {

    public struct Derive: OptionSet, Sendable, Hashable {
        public let rawValue: UInt8

        @inlinable
        public init(rawValue: UInt8) {
            self.rawValue = rawValue
        }
    }
}

extension Witness.Derive {

    public static let mock = Self(rawValue: 1 << 0)

    public static let generator = Self(rawValue: 1 << 1)
}

@attached(member, names: arbitrary)
@attached(memberAttribute)
@attached(
    extension,
    conformances: Witness::__WitnessProtocol,
    Optic::__OpticPrismAccessible,
    names: named(unimplemented),
    named(mock)
)
public macro Witness() =
    #externalMacro(
        module: "Witnesses_Macros_Implementation",
        type: "Plugin.Witness"
    )

@attached(member, names: arbitrary)
@attached(memberAttribute)
@attached(
    extension,
    conformances: Witness::__WitnessProtocol,
    Optic::__OpticPrismAccessible,
    names: named(unimplemented),
    named(mock)
)
public macro Witness(_ derive: Witness.Derive) =
    #externalMacro(
        module: "Witnesses_Macros_Implementation",
        type: "Plugin.Witness"
    )

@attached(member, names: named(_capturedContext))
@attached(memberAttribute)
public macro WitnessScope() =
    #externalMacro(
        module: "Witnesses_Macros_Implementation",
        type: "Plugin.Scope"
    )

@attached(peer, names: arbitrary)
public macro WitnessAccessors() =
    #externalMacro(
        module: "Witnesses_Macros_Implementation",
        type: "Plugin.Accessors"
    )
