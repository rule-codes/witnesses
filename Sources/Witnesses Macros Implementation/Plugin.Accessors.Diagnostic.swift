import SwiftDiagnostics
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

extension Plugin.Accessors {

    enum Diagnostic: String, DiagnosticMessage {
        case requiresStruct
        case noClosureProperties
    }
}

extension Plugin.Accessors.Diagnostic {
    var message: String {
        switch self {
        case .requiresStruct:
            return "@Witness.Accessors can only be applied to structs"

        case .noClosureProperties:
            return "@Witness.Accessors requires at least one closure property"
        }
    }

    var diagnosticID: MessageID {
        MessageID(domain: "Plugin.Accessors", id: rawValue)
    }

    var severity: DiagnosticSeverity { .error }
}
