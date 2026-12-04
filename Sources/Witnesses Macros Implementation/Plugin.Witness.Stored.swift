import SwiftDiagnostics
@_spi(RawSyntax) import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

extension Plugin.Witness {

    struct Stored {
        let name: String
        let type: String
    }
}
