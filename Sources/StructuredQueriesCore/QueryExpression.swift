/// A type that represents a full or partial SQL query.
public protocol QueryExpression<QueryValue> {
  /// The Swift data type representation of the expression's SQL data type.
  ///
  /// For example, a `TEXT` expression may be represented as a `String` query value.
  ///
  /// This type is used to introduce type-safety at the query builder level.
  associatedtype QueryValue

  /// The query fragment associated with this expression.
  var queryFragment: QueryFragment { get }

  static var _columnWidth: Int { get }

  var _allColumns: [any QueryExpression] { get }
}

extension QueryExpression {
  public static var _columnWidth: Int {
    1
  }

  public var _allColumns: [any QueryExpression] {
    [self]
  }
}

#if !hasFeature(Embedded)
  public func _columnWidth<Root, Value: QueryExpression>(_ keyPath: KeyPath<Root, Value>) -> Int {
    Value._columnWidth
  }
#else
  public func _columnWidth<Root, Value: QueryExpression>(_: (Root) -> Value) -> Int {
    Value._columnWidth
  }
#endif

#if !hasFeature(Embedded)
  /// The type of expressions that operators and functions make.
  public typealias _ComputedExpression<QueryValue> = QueryExpression<QueryValue>

  func _computed<QueryValue>(
    _ expression: SQLQueryExpression<QueryValue>
  ) -> SQLQueryExpression<QueryValue> {
    expression
  }
#else
  /// An expression that is not a plain value, such as `1`.
  ///
  /// `Updates` tells the two apart. See `Updates+Embedded.swift`.
  public protocol _ComputedExpression<QueryValue>: QueryExpression {}

  extension AggregateFunctionExpression: _ComputedExpression {}
  extension BinaryOperator: _ComputedExpression {}
  extension BindQueryExpression: _ComputedExpression {}
  extension Cases: _ComputedExpression {}
  extension CoalesceFunction: _ComputedExpression {}
  extension GeneratedColumn: _ComputedExpression {}
  extension LikeOperator: _ComputedExpression {}
  extension QueryFunction: _ComputedExpression {}
  extension Select: _ComputedExpression where From: Table {}
  extension TableColumn: _ComputedExpression {}
  extension UnaryOperator: _ComputedExpression {}

  // NB: Not 'SQLQueryExpression' itself, because 'Updates' already has an overload for it.
  @usableFromInline
  struct _ComputedSQLExpression<QueryValue>: _ComputedExpression {
    @usableFromInline
    let queryFragment: QueryFragment
  }

  func _computed<QueryValue>(
    _ expression: SQLQueryExpression<QueryValue>
  ) -> _ComputedSQLExpression<QueryValue> {
    _ComputedSQLExpression(queryFragment: expression.queryFragment)
  }
#endif
