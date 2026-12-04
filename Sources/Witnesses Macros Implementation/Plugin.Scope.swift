import SwiftDiagnostics
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

extension Plugin {

    public struct Scope {}
}

extension Plugin.Scope: MemberMacro {
    public static func expansion(
        of node: AttributeSyntax,
        providingMembersOf declaration: some DeclGroupSyntax,
        conformingTo protocols: [TypeSyntax],
        in context: some MacroExpansionContext
    ) throws(Never) -> [DeclSyntax] {

        return [
            """
            private let _capturedContext = Witness.Context.Captured()
            """
        ]
    }
}

extension Plugin.Scope: MemberAttributeMacro {
    public static func expansion(
        of node: AttributeSyntax,
        attachedTo declaration: some DeclGroupSyntax,
        providingAttributesFor member: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext
    ) throws(Never) -> [AttributeSyntax] {

        return []
    }
}
