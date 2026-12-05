import SwiftDiagnostics
@_spi(RawSyntax) import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

extension Plugin.Witness.Case {

    struct Parameter: Sendable {
        let label: String?
        let type: String
    }
}
