import SwiftDiagnostics
@_spi(RawSyntax) import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

extension Plugin.Witness.Closure {

    struct Parameter {
        let label: String?
        let internalName: String
        let type: TypeSyntax
        let isInout: Bool

        let ownership: Keyword?
    }
}

extension Plugin.Witness.Closure.Parameter {

    var hasOwnershipAnnotation: Bool {
        isInout || ownership != nil
    }

    var baseType: TypeSyntax {
        var result = type
        if hasOwnershipAnnotation,
            let attributed = result.as(AttributedTypeSyntax.self)
        {
            result = attributed.baseType
        }
        if let attributed = result.as(AttributedTypeSyntax.self) {
            let filtered = attributed.attributes.filter { attr in
                guard case .attribute(let a) = attr else { return true }
                return a.attributeName.trimmedDescription != "escaping"
            }
            if filtered.isEmpty && attributed.specifiers.isEmpty {
                return attributed.baseType.trimmed
            }
            var cleaned = attributed
            cleaned.attributes = filtered
            return TypeSyntax(cleaned).trimmed
        }
        return result.trimmed
    }
}
