import SwiftCompilerPlugin
import SwiftSyntaxMacros

@main
struct Plugin: CompilerPlugin {

    let providingMacros: [any Macro.Type] = [
        Plugin.Witness.self,
        Plugin.Scope.self,
        Plugin.Accessors.self,
    ]
}
