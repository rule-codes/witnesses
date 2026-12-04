import SwiftDiagnostics
@_spi(RawSyntax) import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

extension Plugin.Witness {

    struct Closure {
        let name: String
        let functionType: FunctionTypeSyntax
        let parameters: [Plugin.Witness.Closure.Parameter]
        let hasLabels: Bool
        let isAsync: Bool
        let isThrowing: Bool

        let throwsType: TypeSyntax?
        let returnType: TypeSyntax

        let originalType: TypeSyntax

        let isOptional: Bool
    }
}

extension Plugin.Witness.Closure {

    var isConcurrent: Bool {
        guard let attributed = originalType.as(AttributedTypeSyntax.self) else { return false }
        return attributed.attributes.contains { attr in
            attr.as(AttributeSyntax.self)?.attributeName.trimmedDescription == "concurrent"
        }
    }

    var needsNonsendingAnnotation: Bool {
        guard isAsync else { return false }
        guard let attributed = originalType.as(AttributedTypeSyntax.self) else { return false }
        return attributed.attributes.contains { attr in
            attr.trimmedDescription.hasPrefix("nonisolated")
        }
    }

    var methodName: String { name }

    var throwsAnnotation: String {
        if let throwsType {
            "throws(\(throwsType.trimmedDescription)) "
        } else if isThrowing {
            "throws "
        } else {
            ""
        }
    }

    var derivedFailureType: String {
        if let throwsType {
            return throwsType.trimmedDescription
        }
        return isThrowing ? "any Swift.Error" : "Never"
    }

    var observeDoClause: String {
        if let throwsType {
            return "do throws(\(throwsType.trimmedDescription)) "
        }
        return "do "
    }

    var returnsVoid: Bool {
        let rt = returnType.trimmedDescription
        return rt == "Void" || rt == "()"
    }

    func initLabel(isPublic: Bool) -> String { name }

    var effectSpecifiers: String {
        var specs: [String] = []
        if isAsync { specs.append("async") }
        if isThrowing {
            if let throwsType {
                specs.append("throws(\(throwsType.trimmedDescription))")
            } else {
                specs.append("throws")
            }
        }
        return specs.isEmpty ? "" : " " + specs.joined(separator: " ")
    }

    var awaitPrefix: String {
        isAsync ? "await " : ""
    }

    var tryPrefix: String {
        isThrowing ? "try " : ""
    }

    var returnClause: String {
        returnsVoid ? "" : " -> \(returnType)"
    }

    func closureParameterList(named: Bool) -> String {
        if parameters.isEmpty { return "()" }
        if !named {
            let underscores = parameters.map { _ in "_" }.joined(separator: ", ")
            return "(\(underscores))"
        }
        let parts = parameters.enumerated().map { index, param in
            let n = param.label ?? "p\(index)"
            if param.isInout {
                return "\(n): inout \(param.baseType)"
            } else if let ownership = param.ownership {
                return "\(n): \(ownership) \(param.baseType)"
            }
            return n
        }
        return "(\(parts.joined(separator: ", ")))"
    }

    var callArgumentList: String {
        parameters.enumerated().map { index, param in
            let n = param.label ?? "p\(index)"
            if param.isInout { return "&\(n)" }
            if param.ownership == .consuming { return "consume \(n)" }
            return n
        }.joined(separator: ", ")
    }

    var methodParameterList: String {
        parameters.enumerated().map { index, param in
            let label = param.label ?? "_"
            let internalName = "p\(index)"
            return "\(label) \(internalName): \(param.type)"
        }.joined(separator: ", ")
    }

    var positionalCallArguments: String {
        parameters.enumerated().map { index, param in
            let prefix = param.isInout ? "&" : ""
            return "\(prefix)p\(index)"
        }.joined(separator: ", ")
    }
}
