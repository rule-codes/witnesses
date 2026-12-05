import SwiftDiagnostics
@_spi(RawSyntax) import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

extension Plugin.Witness {

    struct Prism {
        let caseName: String
        let rootTypeName: String
        let parameters: [(label: String?, type: String)]
    }
}
