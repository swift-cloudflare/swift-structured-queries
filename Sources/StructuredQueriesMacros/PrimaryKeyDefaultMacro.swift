import SwiftDiagnostics
public import SwiftSyntax
import SwiftSyntaxBuilder
public import SwiftSyntaxMacros

public enum PrimaryKeyDefaultMacro {}

extension PrimaryKeyDefaultMacro: AccessorMacro {
  public static func expansion(
    of node: AttributeSyntax,
    providingAccessorsOf declaration: some DeclSyntaxProtocol,
    in context: some MacroExpansionContext
  ) throws -> [AccessorDeclSyntax] {
    guard
      let binding = declaration.as(VariableDeclSyntax.self)?.bindings.first,
      let initializer = binding.initializer?.value.as(FunctionCallExprSyntax.self),
      let keyPathArgument = initializer.arguments.first(where: { $0.label?.text == "keyPath" }),
      let property = keyPathArgument.expression.accessedProperty
    else {
      context.diagnose(
        Diagnostic(
          node: node,
          message: MacroExpansionErrorMessage(
            """
            '@_PrimaryKeyDefault' must be applied to a column property initialized with a \
            'keyPath' argument
            """
          )
        )
      )
      return []
    }
    return ["get { \(property.trimmed) }"]
  }
}

extension ExprSyntax {
  /// The name of the property in `\QueryValue.id`, or in `{ $0.id }`, its form in Embedded Swift.
  fileprivate var accessedProperty: TokenSyntax? {
    if let keyPath = self.as(KeyPathExprSyntax.self) {
      keyPath.components.last?.component.as(KeyPathPropertyComponentSyntax.self)?.declName.baseName
    } else {
      self.as(ClosureExprSyntax.self)?.statements.first?.item
        .as(MemberAccessExprSyntax.self)?.declName.baseName
    }
  }
}
