import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

#if canImport(SwiftIfConfig)
  import SwiftIfConfig
#endif

extension MacroExpansionContext {
  /// The argument that tells a column where to find its value in a row.
  ///
  /// This is a key path, or a closure in Embedded Swift, which cannot store a key path.
  func columnAccessor(_ identifier: some SyntaxProtocol) -> ExprSyntax {
    isEmbedded
      ? "{ $0.\(raw: identifier.trimmedDescription) }"
      : "\\QueryValue.\(raw: identifier.trimmedDescription)"
  }

  private var isEmbedded: Bool {
    #if canImport(SwiftSyntax602) && canImport(SwiftIfConfig)
      (try? buildConfiguration?.hasFeature(name: "Embedded")) == true
    #else
      false
    #endif
  }
}
