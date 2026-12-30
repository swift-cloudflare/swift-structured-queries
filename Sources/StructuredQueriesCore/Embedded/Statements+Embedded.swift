#if hasFeature(Embedded)
  // MARK: - Single columns

  // These also take key paths, such as '\.title', which the compiler turns into closures. It can only do
  // without a real key path if the function that calls the closure is '@_transparent'.

  extension Table {
    /// A where clause filtered by a Boolean key path.
    @_disfavoredOverload
    @_transparent
    public static func `where`(
      _ predicate: (TableColumns) -> some QueryExpression<some _OptionalPromotable<Bool?>>
    ) -> Where<Self> {
      _where(predicate(columns).queryFragment)
    }

    /// A select statement for a column of this table.
    @_transparent
    public static func select<ResultColumn: QueryExpression>(
      _ selection: (TableColumns) -> ResultColumn
    ) -> Select<ResultColumn.QueryValue, Self, ()>
    where ResultColumn.QueryValue: QueryRepresentable {
      _select(selection(columns))
    }

    /// A select statement for this table ordered by the given column.
    @_disfavoredOverload
    @_transparent
    public static func order(
      by ordering: (TableColumns) -> some QueryExpression
    ) -> SelectOf<Self> {
      _order(ordering(columns).queryFragment)
    }

    /// A select statement for this table grouped by the given column.
    @_transparent
    public static func group<C: QueryExpression>(
      by grouping: (TableColumns) -> C
    ) -> SelectOf<Self> {
      _group(grouping(columns).queryFragment)
    }

    @usableFromInline
    static func _group(_ grouping: QueryFragment) -> SelectOf<Self> {
      Where<Self>()._group(grouping)
    }

    @usableFromInline
    static func _where(_ predicate: QueryFragment) -> Where<Self> {
      Where(predicates: [predicate])
    }

    @usableFromInline
    static func _select<C: QueryExpression>(_ column: C) -> Select<C.QueryValue, Self, ()> {
      Where<Self>()._select(column)
    }

    @usableFromInline
    static func _order(_ ordering: QueryFragment) -> SelectOf<Self> {
      Where<Self>()._order(ordering)
    }
  }

  extension Where {
    /// Adds a condition to a where clause.
    @_disfavoredOverload
    @_transparent
    public func `where`(
      _ predicate: (From.TableColumns) -> some QueryExpression<some _OptionalPromotable<Bool?>>
    ) -> Self {
      _where(predicate(From.columns).queryFragment)
    }

    /// A select statement for a column of the filtered table.
    @_transparent
    public func select<C: QueryExpression>(
      _ selection: (From.TableColumns) -> C
    ) -> Select<C.QueryValue, From, ()>
    where C.QueryValue: QueryRepresentable {
      _select(selection(From.columns))
    }

    /// A select statement for the filtered table ordered by the given column.
    @_disfavoredOverload
    @_transparent
    public func order(
      by ordering: (From.TableColumns) -> some QueryExpression
    ) -> SelectOf<From> {
      _order(ordering(From.columns).queryFragment)
    }

    /// A select statement for the filtered table grouped by the given column.
    @_transparent
    public func group<C: QueryExpression>(
      by grouping: (From.TableColumns) -> C
    ) -> SelectOf<From> {
      _group(grouping(From.columns).queryFragment)
    }

    @usableFromInline
    func _group(_ grouping: QueryFragment) -> SelectOf<From> {
      asSelect()._group([grouping])
    }

    public static subscript(dynamicMember keyPath: KeyPath<From.Type, Self>) -> Self {
      @_transparent get { From.self[keyPath: keyPath] }
    }

    public subscript(dynamicMember keyPath: KeyPath<From.Type, Self>) -> Self {
      @_transparent get { self + From.self[keyPath: keyPath] }
    }

    @usableFromInline
    func _where(_ predicate: QueryFragment) -> Self {
      var `where` = self
      `where`.predicates.append(predicate)
      return `where`
    }

    @usableFromInline
    func _select<C: QueryExpression>(_ column: C) -> Select<C.QueryValue, From, ()> {
      asSelect()._select { [column.queryFragment] }
    }

    @usableFromInline
    func _order(_ ordering: QueryFragment) -> SelectOf<From> {
      asSelect()._order([ordering])
    }
  }

  extension Select where From: Table {
    /// Creates a new select statement from this one by appending a predicate to its `WHERE` clause.
    @_disfavoredOverload
    @_transparent
    public func `where`(
      _ predicate: (From.TableColumns) -> some QueryExpression<some _OptionalPromotable<Bool?>>
    ) -> Self
    where Joins == () {
      _whereFragment(predicate(From.columns).queryFragment)
    }

    /// Creates a new select statement from this one by selecting the given column.
    @_transparent
    public func select<C: QueryExpression>(
      _ selection: (From.TableColumns) -> C
    ) -> Select<C.QueryValue, From, ()>
    where Columns == (), C.QueryValue: QueryRepresentable, Joins == () {
      _selectColumn(selection(From.columns))
    }

    /// Creates a new select statement from this one by appending a column to its `ORDER BY` clause.
    @_disfavoredOverload
    @_transparent
    public func order(by ordering: (From.TableColumns) -> some QueryExpression) -> Self
    where Joins == () {
      _orderFragment(ordering(From.columns).queryFragment)
    }

    /// Creates a new select statement from this one by appending a column to its `GROUP BY` clause.
    @_transparent
    public func group<C: QueryExpression>(by grouping: (From.TableColumns) -> C) -> Self
    where Joins == () {
      _groupFragment(grouping(From.columns).queryFragment)
    }

    @usableFromInline
    func _groupFragment(_ grouping: QueryFragment) -> Self { _group([grouping]) }

    /// Combines this statement with one that the table defines.
    public subscript<S: SelectStatement<(), From, ()>>(
      dynamicMember keyPath: KeyPath<From.Type, S>
    ) -> Self {
      @_transparent get { _merging(From.self[keyPath: keyPath]) }
    }

    @usableFromInline
    func _whereFragment(_ predicate: QueryFragment) -> Self { _where([predicate]) }

    @usableFromInline
    func _orderFragment(_ ordering: QueryFragment) -> Self { _order([ordering]) }

    @usableFromInline
    func _selectColumn<C: QueryExpression>(_ column: C) -> Select<C.QueryValue, From, Joins> {
      _select { [column.queryFragment] }
    }

    @usableFromInline
    func _merging(_ other: some SelectStatement<(), From, ()>) -> Self {
      var select = self
      select.clauses = clauses.merging(other.asSelect().clauses)
      return select
    }
  }

  extension Delete {
    @_disfavoredOverload
    @_transparent
    public func `where`(
      _ predicate: (From.TableColumns) -> some QueryExpression<some _OptionalPromotable<Bool?>>
    ) -> Self {
      _where(predicate(From.columns).queryFragment)
    }

    @usableFromInline
    func _where(_ predicate: QueryFragment) -> Self {
      var delete = self
      delete.where.append(predicate)
      return delete
    }
  }

  extension Update {
    @_disfavoredOverload
    @_transparent
    public func `where`(
      _ predicate: (From.TableColumns) -> some QueryExpression<some _OptionalPromotable<Bool?>>
    ) -> Self {
      _where(predicate(From.columns).queryFragment)
    }

    @usableFromInline
    func _where(_ predicate: QueryFragment) -> Self {
      var update = self
      update.where.append(predicate)
      return update
    }
  }

  // MARK: - Rows

  extension PrimaryKeyedTable {
    /// A delete statement for a table row.
    public static func delete(_ row: Self) -> DeleteOf<Self> {
      delete().where { $0.primaryKey.eq(PrimaryKey(queryOutput: row.primaryKey)) }
    }

    /// An update statement for the values of a given record.
    public static func update(_ row: Self) -> UpdateOf<Self> {
      update { updates in
        for column in TableColumns.writableColumns
        where !columns.primaryKey._names.contains(column.name) {
          updates._set(column.name, column._expression(of: row).queryFragment)
        }
      }
      .where { $0.primaryKey.eq(PrimaryKey(queryOutput: row.primaryKey)) }
    }

    /// An insert statement that updates the row if its primary key exists already.
    public static func upsert(
      @InsertValuesBuilder<Self> values: () -> ValuesRows<Self>
    ) -> InsertOf<Self> {
      insert(
        values: values,
        onConflict: { $0.primaryKey },
        doUpdate: { updates, _ in
          for (column, excluded) in zip(
            Draft.TableColumns.writableColumns, Excluded.writableColumns
          )
          where !columns.primaryKey._names.contains(column.name) {
            updates._set(column.name, excluded.queryFragment)
          }
        }
      )
    }
  }

  func _writableRows<T: Table>(_ values: [T]) -> [[QueryFragment]] {
    values.map { value in
      T.TableColumns.writableColumns.map { $0._expression(of: value).queryFragment }
    }
  }

  // MARK: - Rendering

  extension Statement {
    public var _hasUpsertParsingAmbiguity: Bool { false }
  }

  extension SelectStatement {
    public var _hasUpsertParsingAmbiguity: Bool {
      let clauses = _selectClauses
      return !clauses.isEmpty
        && clauses.joins.isEmpty
        && clauses.where.isEmpty
        && clauses.group.isEmpty
        && clauses.having.isEmpty
        && clauses.order.isEmpty
        && clauses.limit == nil
    }
  }

  extension Select: PartialSelectStatement, Statement, QueryExpression where From: Table {
    public typealias QueryValue = Columns

    // This is the 'query' of 'Select.swift' for a 'From' that is known to be a table.
    public var query: QueryFragment {
      guard !clauses.isEmpty else { return "" }
      var query: QueryFragment = "SELECT"
      let columns =
        clauses.columns.isEmpty
        ? $_isSelecting.withValue(true) { [From._allColumnsFragment] }
          + clauses.joins.map { $0.tableColumns }
        : clauses.columns
      if clauses.distinct {
        query.append(" DISTINCT")
      }
      query.append(" \(columns.joined(separator: ", "))")
      query.append("\(.newlineOrSpace)FROM ")
      if let tableReference = clauses.from {
        query.append(tableReference)
      } else {
        if let schemaName = From.schemaName {
          query.append("\(quote: schemaName).")
        }
        query.append(From.tableFragment)
      }
      if let tableAlias = From.tableAlias {
        query.append(" AS \(quote: tableAlias)")
      }
      for join in clauses.joins {
        query.append("\(.newlineOrSpace)\(join)")
      }
      if !clauses.where.isEmpty {
        let predicates: [QueryFragment] = clauses.where.map { "(\($0))" }
        query.append("\(.newlineOrSpace)WHERE \(predicates.joined(separator: " AND "))")
      }
      if !clauses.group.isEmpty {
        query.append("\(.newlineOrSpace)GROUP BY \(clauses.group.joined(separator: ", "))")
      }
      if !clauses.having.isEmpty {
        let predicates: [QueryFragment] = clauses.having.map { "(\($0))" }
        query.append("\(.newlineOrSpace)HAVING \(predicates.joined(separator: " AND "))")
      }
      if !clauses.order.isEmpty {
        query.append("\(.newlineOrSpace)ORDER BY \(clauses.order.joined(separator: ", "))")
      }
      if let limit = clauses.limit {
        query.append("\(.newlineOrSpace)\(limit)")
      }
      return query
    }
  }

  // MARK: - Clauses

  extension Select where From: Table {
    /// A select statement that returns no more than this number of rows.
    public func limit(_ maxLength: (any QueryExpression<Int>)?) -> Self {
      _limited(maxLength?.queryFragment)
    }

    /// A select statement that skips this number of rows.
    public func offset(_ offset: (any QueryExpression<Int>)?) -> Self {
      _offsetted(offset?.queryFragment)
    }

    func _select<C>(_ columns: () -> [QueryFragment]) -> Select<C, From, Joins> {
      var clauses = clauses
      clauses.columns += $_isSelecting.withValue(true) { columns() }
      return Select<C, From, Joins>(clauses: clauses)
    }

    func _where(_ predicates: [QueryFragment]) -> Self {
      var select = self
      select.clauses.where += predicates
      return select
    }

    func _having(_ predicates: [QueryFragment]) -> Self {
      var select = self
      select.clauses.having += predicates
      return select
    }

    func _order(_ ordering: [QueryFragment]) -> Self {
      var select = self
      select.clauses.order += ordering
      return select
    }

    func _group(_ grouping: [QueryFragment]) -> Self {
      var select = self
      select.clauses.group += grouping
      return select
    }

    func _limited(_ maxLength: QueryFragment?) -> Self {
      guard let maxLength else { return self }
      var select = self
      select.clauses.limit = _LimitClause(maxLength: maxLength, offset: clauses.limit?.offset)
      return select
    }

    func _offsetted(_ offset: QueryFragment?) -> Self {
      guard let offset else { return self }
      var select = self
      select.clauses.limit = _LimitClause(maxLength: clauses.limit?.maxLength, offset: offset)
      return select
    }

    func _join<F: Table, ResultFrom, ResultJoins>(
      _ operator: _JoinClause.Operator?,
      _ other: some SelectStatement<(), F, ()>,
      on constraint: some QueryExpression<Bool>
    ) -> Select<(), ResultFrom, ResultJoins> {
      // Not '_selectClauses', which leaves out the default scope of a 'Where'.
      let other = other.asSelect().clauses
      let join = _JoinClause(
        operator: `operator`,
        tableReference: other.from,
        table: F.self,
        constraint: constraint
      )
      var clauses = clauses
      clauses.isEmpty = clauses.isEmpty || other.isEmpty
      clauses.distinct = clauses.distinct || other.distinct
      clauses.columns += other.columns
      clauses.joins += [join] + other.joins
      clauses.where += other.where
      clauses.group += other.group
      clauses.having += other.having
      clauses.order += other.order
      clauses.limit = other.limit ?? clauses.limit
      return Select<(), ResultFrom, ResultJoins>(clauses: clauses)
    }
  }

  extension _SelectClauses {
    func merging(_ other: Self) -> Self {
      var clauses = self
      clauses.isEmpty = isEmpty || other.isEmpty
      clauses.distinct = distinct || other.distinct
      clauses.columns += other.columns
      clauses.from = other.from ?? from
      clauses.joins += other.joins
      clauses.where = (`where` + other.where).removingDuplicates()
      clauses.group = (group + other.group).removingDuplicates()
      clauses.having = (having + other.having).removingDuplicates()
      clauses.order = (order + other.order).removingDuplicates()
      clauses.limit = other.limit ?? limit
      return clauses
    }
  }

  // The rows of 'VALUES' are read through key paths, so nothing needs to know about them here.
  package struct ValuesElement: Sendable {
    static func elements<Value>(for _: Value.Type) -> [ValuesElement] { [] }
  }

  extension Table {
    package static var valuesElement: ValuesElement { ValuesElement() }

    package static var writableValuesElement: ValuesElement { ValuesElement() }
  }

  extension ValuesRows {
    init(rows: [[QueryFragment]]) {
      self.init(rows: rows, elements: [])
    }
  }
#endif
