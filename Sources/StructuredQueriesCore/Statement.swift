/// A type that represents a full SQL query.
public protocol Statement<QueryValue>: QueryExpression {
  /// A type representing the table being queried, if any.
  associatedtype From

  /// A type representing tables joined to the ``From`` table.
  associatedtype Joins = ()

  /// A fragment representing the full query of this statement.
  var query: QueryFragment { get }

  #if hasFeature(Embedded)
    // Elsewhere this is a protocol of its own, but Embedded Swift cannot cast to protocols.
    /// Whether SQLite would read the `ON` of an upsert after this statement as a join constraint.
    var _hasUpsertParsingAmbiguity: Bool { get }
  #endif
}

extension Statement {
  public var queryFragment: QueryFragment {
    "(\(.newline)\(query.indented())\(.newline))"
  }
}
