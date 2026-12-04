import SwiftDiagnostics
@_spi(RawSyntax) import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

extension Plugin.Witness {

    enum Diagnostic: String, DiagnosticMessage {
        case requiresStructOrEnum
        case noClosureProperties
        case noEnumCases
    }
}

extension Plugin.Witness.Diagnostic {
    var message: String {
        switch self {
        case .requiresStructOrEnum:
            return "@Witness can only be applied to structs or enums"

        case .noClosureProperties:
            return "@Witness requires at least one closure property"

        case .noEnumCases:
            return "@Witness requires at least one enum case"
        }
    }

    var diagnosticID: MessageID {
        MessageID(domain: "Plugin.Witness", id: rawValue)
    }

    var severity: DiagnosticSeverity { .error }
}
