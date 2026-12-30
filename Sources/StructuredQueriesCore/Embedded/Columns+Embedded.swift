#if hasFeature(Embedded)
  // Embedded Swift has no key paths at run time. A key path literal still works where the compiler
  // can apply it in place, so the accessors here are '@_transparent' and only look the column up. The
  // rest happens in ordinary functions.
  //
  // It cannot open an existential to call a generic function either, so columns of unknown types
  // offer what callers need as requirements of 'TableColumnExpression'.

  /// A type representing a table column.
  ///
  /// This protocol provides type erasure over a table's columns. You should not conform to this
  /// protocol directly.
  // NB: Elsewhere this protocol knows the table and the type of its value. An existential of such a
  //     protocol needs the conformances of both, which the Embedded Swift 6.4 compiler fails to emit.
  public protocol TableColumnExpression: QueryExpression {
    /// The name of the table column.
    var name: String { get }

    /// The value of this column in a row, which has to be of the type of its table.
    func _expression(of root: Any) -> any QueryExpression

    func _decoding(_ queryFragment: QueryFragment) -> QueryFragment
  }

  /// A type representing a _writable_ table column, _i.e._ not a generated column.
  public protocol WritableTableColumnExpression: TableColumnExpression {}

  extension TableColumnExpression {
    package var returningFragment: QueryFragment {
      _decoding("\(quote: name)")
    }
  }

  extension TableColumnExpression where Self: _TableColumnExpression, Self.Value: QueryBindable {
    public var _names: [String] { [name] }

    public func _expression(of root: Any) -> any QueryExpression {
      Value(queryOutput: _value(of: root as! Root))
    }

    public func _decoding(_ queryFragment: QueryFragment) -> QueryFragment {
      Value.queryFragment(decoding: queryFragment)
    }
  }

  /// A column of another table, seen from a row of `Root`.
  struct _ErasedColumn<Root: Table>: WritableTableColumnExpression {
    typealias QueryValue = Never

    let base: any TableColumnExpression
    let get: (Root) -> Any?

    var name: String { base.name }

    func _expression(of root: Any) -> any QueryExpression {
      guard let value = get(root as! Root) else { return SQLQueryExpression<Never>("NULL") }
      return base._expression(of: value)
    }

    func _decoding(_ queryFragment: QueryFragment) -> QueryFragment {
      base._decoding(queryFragment)
    }

    var queryFragment: QueryFragment {
      let column: QueryFragment = "\(Root.self).\(quote: name)"
      return _isSelecting ? _decoding(column) : column
    }
  }

  extension Table {
    public static subscript<Member: _TableColumnExpression>(
      dynamicMember keyPath: KeyPath<TableColumns, Member>
    ) -> Member {
      @_transparent get { columns[keyPath: keyPath] }
    }

    public var query: QueryFragment {
      let columns: [QueryFragment] = TableColumns.allColumns.map {
        "\($0._expression(of: self).queryFragment) AS \(quote: $0.name)"
      }
      return "SELECT \(columns.joined(separator: ", "))"
    }

    public var queryFragment: QueryFragment {
      TableColumns.allColumns.map { $0._expression(of: self).queryFragment }.joined(separator: ", ")
    }

    public var _allColumns: [any QueryExpression] {
      TableColumns.allColumns.map { $0._expression(of: self) }
    }
  }

  extension TableDefinition where QueryValue: TableDraft {
    public subscript<Member>(
      dynamicMember keyPath: KeyPath<QueryValue.SourceTable.TableColumns, Member>
    ) -> Member {
      @_transparent get { QueryValue.SourceTable.columns[keyPath: keyPath] }
    }
  }

  extension PrimaryKeyedTable {
    /// This table's primary key.
    public var primaryKey: PrimaryKey.QueryOutput {
      Self.columns.primaryKey._value(of: self)
    }
  }

  // MARK: - Aliases

  extension TableAlias.TableColumns {
    public static var allColumns: [any TableColumnExpression] {
      Base.TableColumns.allColumns.map { column in
        _ErasedColumn<TableAlias>(base: column) { $0.base }
      }
    }

    public static var writableColumns: [any WritableTableColumnExpression] {
      Base.TableColumns.writableColumns.map { column in
        _ErasedColumn<TableAlias>(base: column) { $0.base }
      }
    }

    public subscript<Member>(
      dynamicMember keyPath: KeyPath<Base.TableColumns, TableColumn<Base, Member>>
    ) -> TableColumn<TableAlias, Member> {
      @_transparent get { _alias(Base.columns[keyPath: keyPath]) }
    }

    public subscript<Member>(
      dynamicMember keyPath: KeyPath<Base.TableColumns, GeneratedColumn<Base, Member>>
    ) -> GeneratedColumn<TableAlias, Member> {
      @_transparent get { _alias(Base.columns[keyPath: keyPath]) }
    }

    public subscript<Member>(
      dynamicMember keyPath: KeyPath<Base.TableColumns, ColumnGroup<Base, Member>>
    ) -> ColumnGroup<TableAlias, Member> {
      @_transparent get { _alias(Base.columns[keyPath: keyPath]) }
    }

    public subscript<Member>(
      dynamicMember keyPath: KeyPath<Base.TableColumns, OptionalColumnGroup<Base, Member>>
    ) -> OptionalColumnGroup<TableAlias, Member> {
      @_transparent get { _alias(Base.columns[keyPath: keyPath]) }
    }

    @usableFromInline
    func _alias<Member>(_ column: TableColumn<Base, Member>) -> TableColumn<TableAlias, Member> {
      TableColumn(column.name, keyPath: { column._value(of: $0.base) })
    }

    @usableFromInline
    func _alias<Member>(
      _ column: GeneratedColumn<Base, Member>
    ) -> GeneratedColumn<TableAlias, Member> {
      GeneratedColumn(column.name, keyPath: { column._value(of: $0.base) })
    }

    @usableFromInline
    func _alias<Member>(_ column: ColumnGroup<Base, Member>) -> ColumnGroup<TableAlias, Member> {
      ColumnGroup(column.name, keyPath: { column._value(of: $0.base) })
    }

    @usableFromInline
    func _alias<Member>(
      _ column: OptionalColumnGroup<Base, Member>
    ) -> OptionalColumnGroup<TableAlias, Member> {
      OptionalColumnGroup(
        base: ColumnGroup(column.name, keyPath: { column._value(of: $0.base) })
      )
    }
  }

  extension TableAlias.TableColumns.PrimaryColumn {
    public func _value(of root: TableAlias) -> Base.PrimaryKey.QueryOutput {
      Base.columns.primaryKey._value(of: root.base)
    }
  }

  extension TableAlias.TableColumns.PrimaryColumn
  where Base.TableColumns.PrimaryColumn: TableColumnExpression {
    public func _expression(of root: Any) -> any QueryExpression {
      Base.columns.primaryKey._expression(of: (root as! TableAlias).base)
    }

    public func _decoding(_ queryFragment: QueryFragment) -> QueryFragment {
      Base.columns.primaryKey._decoding(queryFragment)
    }
  }

  // MARK: - Optional tables

  extension Optional.TableColumns {
    public static var allColumns: [any TableColumnExpression] {
      Wrapped.TableColumns.allColumns.map { column in
        _ErasedColumn<Wrapped?>(base: column) { $0.map { $0 as Any } }
      }
    }

    public static var writableColumns: [any WritableTableColumnExpression] {
      Wrapped.TableColumns.writableColumns.map { column in
        _ErasedColumn<Wrapped?>(base: column) { $0.map { $0 as Any } }
      }
    }

    public subscript<Member>(
      dynamicMember keyPath: KeyPath<Wrapped.TableColumns, TableColumn<Wrapped, Member>>
    ) -> TableColumn<Wrapped?, Member?> {
      @_transparent get { _optional(Wrapped.columns[keyPath: keyPath]) }
    }

    public subscript<Member>(
      dynamicMember keyPath: KeyPath<Wrapped.TableColumns, GeneratedColumn<Wrapped, Member>>
    ) -> GeneratedColumn<Wrapped?, Member?> {
      @_transparent get { _optional(Wrapped.columns[keyPath: keyPath]) }
    }

    public subscript<Member>(
      dynamicMember keyPath: KeyPath<Wrapped.TableColumns, ColumnGroup<Wrapped, Member>>
    ) -> OptionalColumnGroup<Wrapped?, Member> {
      @_transparent get { _optional(Wrapped.columns[keyPath: keyPath]) }
    }

    public subscript<Member>(
      dynamicMember keyPath: KeyPath<Wrapped.TableColumns, OptionalColumnGroup<Wrapped, Member>>
    ) -> OptionalColumnGroup<Wrapped?, Member> {
      @_transparent get { _optional(Wrapped.columns[keyPath: keyPath]) }
    }

    @usableFromInline
    func _optional<Member>(
      _ column: TableColumn<Wrapped, Member>
    ) -> TableColumn<Wrapped?, Member?> {
      TableColumn(column.name, keyPath: { $0.map { column._value(of: $0) } })
    }

    @usableFromInline
    func _optional<Member>(
      _ column: GeneratedColumn<Wrapped, Member>
    ) -> GeneratedColumn<Wrapped?, Member?> {
      GeneratedColumn(column.name, keyPath: { $0.map { column._value(of: $0) } })
    }

    @usableFromInline
    func _optional<Member>(
      _ column: ColumnGroup<Wrapped, Member>
    ) -> OptionalColumnGroup<Wrapped?, Member> {
      OptionalColumnGroup(
        base: ColumnGroup(column.name, keyPath: { $0.map { column._value(of: $0) } })
      )
    }

    @usableFromInline
    func _optional<Member>(
      _ column: OptionalColumnGroup<Wrapped, Member>
    ) -> OptionalColumnGroup<Wrapped?, Member> {
      OptionalColumnGroup(
        base: ColumnGroup(column.name, keyPath: { $0.flatMap { column._value(of: $0) } })
      )
    }
  }

  extension Optional.TableColumns.PrimaryColumn {
    public func _value(of root: Wrapped?) -> Wrapped.PrimaryKey.QueryOutput? {
      root.map { Wrapped.columns.primaryKey._value(of: $0) }
    }
  }

  extension Optional.TableColumns.PrimaryColumn
  where Wrapped.TableColumns.PrimaryColumn: TableColumnExpression {
    public func _expression(of root: Any) -> any QueryExpression {
      guard let row = root as! Wrapped? else { return SQLQueryExpression<Never>("NULL") }
      return Wrapped.columns.primaryKey._expression(of: row)
    }

    public func _decoding(_ queryFragment: QueryFragment) -> QueryFragment {
      Wrapped.columns.primaryKey._decoding(queryFragment)
    }
  }

  // MARK: - Column groups

  extension ColumnGroup {
    public var _allColumns: [any TableColumnExpression] {
      Values.QueryOutput.TableColumns.allColumns.map { column in
        _ErasedColumn<Root>(base: column) { _value(of: $0) }
      }
    }

    public var _writableColumns: [any WritableTableColumnExpression] {
      Values.QueryOutput.TableColumns.writableColumns.map { column in
        _ErasedColumn<Root>(base: column) { _value(of: $0) }
      }
    }

    public subscript<Member>(
      dynamicMember keyPath: KeyPath<Values.TableColumns, TableColumn<Values.QueryOutput, Member>>
    ) -> TableColumn<Root, Member> {
      @_transparent get { _member(Values.columns[keyPath: keyPath]) }
    }

    public subscript<Member>(
      dynamicMember keyPath: KeyPath<
        Values.TableColumns, GeneratedColumn<Values.QueryOutput, Member>
      >
    ) -> GeneratedColumn<Root, Member> {
      @_transparent get { _member(Values.columns[keyPath: keyPath]) }
    }

    public subscript<Member>(
      dynamicMember keyPath: KeyPath<Values.TableColumns, ColumnGroup<Values.QueryOutput, Member>>
    ) -> ColumnGroup<Root, Member> {
      @_transparent get { _member(Values.columns[keyPath: keyPath]) }
    }

    public subscript<Member>(
      dynamicMember keyPath: KeyPath<
        Values.TableColumns, OptionalColumnGroup<Values.QueryOutput, Member>
      >
    ) -> OptionalColumnGroup<Root, Member> {
      @_transparent get { _member(Values.columns[keyPath: keyPath]) }
    }

    @usableFromInline
    func _member<Member>(
      _ column: TableColumn<Values.QueryOutput, Member>
    ) -> TableColumn<Root, Member> {
      TableColumn(
        column.name,
        keyPath: { column._value(of: _value(of: $0)) },
        default: column.defaultValue
      )
    }

    @usableFromInline
    func _member<Member>(
      _ column: GeneratedColumn<Values.QueryOutput, Member>
    ) -> GeneratedColumn<Root, Member> {
      GeneratedColumn(
        column.name,
        keyPath: { column._value(of: _value(of: $0)) },
        default: column.defaultValue
      )
    }

    @usableFromInline
    func _member<Member>(
      _ column: ColumnGroup<Values.QueryOutput, Member>
    ) -> ColumnGroup<Root, Member> {
      ColumnGroup<Root, Member>(
        column.name,
        keyPath: { column._value(of: _value(of: $0)) },
        default: column.defaultValue
      )
    }

    @usableFromInline
    func _member<Member>(
      _ column: OptionalColumnGroup<Values.QueryOutput, Member>
    ) -> OptionalColumnGroup<Root, Member> {
      OptionalColumnGroup(
        base: ColumnGroup<Root, Member?>(
          column.name,
          keyPath: { column._value(of: _value(of: $0)) }
        )
      )
    }
  }

  extension OptionalColumnGroup {
    public subscript<Member>(
      dynamicMember keyPath: KeyPath<
        Values.QueryOutput.TableColumns, TableColumn<Values.QueryOutput, Member>
      >
    ) -> TableColumn<Root, Member?> {
      @_transparent get { _member(Values.QueryOutput.columns[keyPath: keyPath]) }
    }

    public subscript<Member>(
      dynamicMember keyPath: KeyPath<
        Values.QueryOutput.TableColumns, ColumnGroup<Values.QueryOutput, Member>
      >
    ) -> OptionalColumnGroup<Root, Member> {
      @_transparent get { _member(Values.QueryOutput.columns[keyPath: keyPath]) }
    }

    public subscript<Member>(
      dynamicMember keyPath: KeyPath<
        Values.QueryOutput.TableColumns, OptionalColumnGroup<Values.QueryOutput, Member>
      >
    ) -> OptionalColumnGroup<Root, Member> {
      @_transparent get { _member(Values.QueryOutput.columns[keyPath: keyPath]) }
    }

    @usableFromInline
    func _member<Member>(
      _ column: TableColumn<Values.QueryOutput, Member>
    ) -> TableColumn<Root, Member?> {
      TableColumn(column.name, keyPath: { _value(of: $0).map { column._value(of: $0) } })
    }

    @usableFromInline
    func _member<Member>(
      _ column: ColumnGroup<Values.QueryOutput, Member>
    ) -> OptionalColumnGroup<Root, Member> {
      OptionalColumnGroup<Root, Member>(
        base: ColumnGroup(column.name, keyPath: { _value(of: $0).map { column._value(of: $0) } })
      )
    }

    @usableFromInline
    func _member<Member>(
      _ column: OptionalColumnGroup<Values.QueryOutput, Member>
    ) -> OptionalColumnGroup<Root, Member> {
      OptionalColumnGroup<Root, Member>(
        base: ColumnGroup(
          column.name,
          keyPath: { _value(of: $0).flatMap { column._value(of: $0) } }
        )
      )
    }
  }
#endif
