import SwiftDiagnostics
@_spi(RawSyntax) import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

extension Plugin.Witness {

    struct Options: OptionSet {
        let rawValue: UInt8
    }
}

extension Plugin.Witness.Options {
    static let mock = Self(rawValue: 1 << 0)
    static let generator = Self(rawValue: 1 << 1)
}
