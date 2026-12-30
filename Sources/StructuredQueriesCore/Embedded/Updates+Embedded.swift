#if hasFeature(Embedded)
  extension Updates {
    // NB: Elsewhere a column is an 'any QueryExpression<Value>' here. Embedded Swift can neither pass
    //     that to generic functions, such as '+', nor make one of the opaque type that they return. So
    //     this is for reading, and the next two are for assigning a value and any other expression.
    public subscript<Value>(
      dynamicMember keyPath: KeyPath<Base.TableColumns, TableColumn<Base, Value>>
    ) -> SQLQueryExpression<Value> {
      @_transparent get { SQLQueryExpression(Base.columns[keyPath: keyPath]) }
      @_transparent set { _set(Base.columns[keyPath: keyPath].name, newValue.queryFragment) }
    }

    @_disfavoredOverload
    public subscript<Value>(
      dynamicMember keyPath: KeyPath<Base.TableColumns, TableColumn<Base, Value>>
    ) -> any QueryExpression<Value> {
      @_transparent get { Base.columns[keyPath: keyPath] }
      @_transparent set { _set(Base.columns[keyPath: keyPath].name, newValue.queryFragment) }
    }

    public subscript<Value, Expression: _ComputedExpression<Value>>(
      dynamicMember keyPath: KeyPath<Base.TableColumns, TableColumn<Base, Value>>
    ) -> Expression {
      @available(*, unavailable, message: "This is only for assignments")
      get { fatalError() }
      @_transparent set { _set(Base.columns[keyPath: keyPath].name, newValue.queryFragment) }
    }

    public subscript<Value: Table>(
      dynamicMember keyPath: KeyPath<Base.TableColumns, ColumnGroup<Base, Value>>
    ) -> UpdatesGroup<Base, Value> {
      @_transparent get { UpdatesGroup(_group: Base.columns[keyPath: keyPath]) }
      @_transparent set { _set(newValue) }
    }

    public subscript<Value>(
      dynamicMember keyPath: KeyPath<Base.TableColumns, OptionalColumnGroup<Base, Value>>
    ) -> UpdatesGroup<Base, Value?> {
      @_transparent get { UpdatesGroup(_optionalGroup: Base.columns[keyPath: keyPath]) }
      @_transparent set { _set(newValue) }
    }

    // NB: This is optional so that a member, as in '$0.group.column = 1', is not one of this value.
    @_disfavoredOverload
    public subscript<Value: QueryExpression>(
      dynamicMember keyPath: KeyPath<Base.TableColumns, ColumnGroup<Base, Value>>
    ) -> Value.QueryOutput? {
      @available(
        *,
        unavailable,
        message: """
          Use '#bind' to explicitly wrap this value in a query expression: '$0.column = #bind(value)'
          """
      )
      get { fatalError() }
      @_transparent set { _set(newValue, Value?.self) }
    }

    @_disfavoredOverload
    public subscript<Value>(
      dynamicMember keyPath: KeyPath<Base.TableColumns, OptionalColumnGroup<Base, Value>>
    ) -> Value.QueryOutput? {
      @available(
        *,
        unavailable,
        message: """
          Use '#bind' to explicitly wrap this value in a query expression: '$0.column = #bind(value)'
          """
      )
      get { fatalError() }
      @_transparent set { _set(newValue, Value?.self) }
    }

    @usableFromInline
    mutating func _set(_ name: String, _ value: QueryFragment) {
      updates.append((name, value))
    }

    @usableFromInline
    mutating func _set<Values>(_ group: UpdatesGroup<Base, Values>) {
      updates.append(contentsOf: group.updates)
    }

    @usableFromInline
    mutating func _set<Value: Table>(_ row: Value.QueryOutput, _: Value.Type) {
      let row = Value(queryOutput: row)
      for column in Value.TableColumns.writableColumns {
        updates.append((column.name, column._expression(of: row).queryFragment))
      }
    }
  }

  extension UpdatesGroup {
    @usableFromInline
    init(_group group: ColumnGroup<Base, Values>) {
      self.init(group: group)
    }

    @usableFromInline
    init<Value>(_optionalGroup group: OptionalColumnGroup<Base, Value>) where Values == Value? {
      self.init(group: group.base)
    }

    public subscript<Member>(
      dynamicMember keyPath: KeyPath<Values.TableColumns, TableColumn<Values.QueryOutput, Member>>
    ) -> SQLQueryExpression<Member> {
      @_transparent get { SQLQueryExpression(_member(Values.columns[keyPath: keyPath])) }
      @_transparent set { _set(Values.columns[keyPath: keyPath].name, newValue.queryFragment) }
    }

    @_disfavoredOverload
    public subscript<Member>(
      dynamicMember keyPath: KeyPath<Values.TableColumns, TableColumn<Values.QueryOutput, Member>>
    ) -> any QueryExpression<Member> {
      @_transparent get { _member(Values.columns[keyPath: keyPath]) }
      @_transparent set { _set(Values.columns[keyPath: keyPath].name, newValue.queryFragment) }
    }

    public subscript<Member, Expression: _ComputedExpression<Member>>(
      dynamicMember keyPath: KeyPath<Values.TableColumns, TableColumn<Values.QueryOutput, Member>>
    ) -> Expression {
      @available(*, unavailable, message: "This is only for assignments")
      get { fatalError() }
      @_transparent set { _set(Values.columns[keyPath: keyPath].name, newValue.queryFragment) }
    }

    public subscript<Member>(
      dynamicMember keyPath: KeyPath<Values.TableColumns, ColumnGroup<Values.QueryOutput, Member>>
    ) -> UpdatesGroup<Base, Member> {
      @_transparent get { _member(Values.columns[keyPath: keyPath]) }
      @_transparent set { _set(newValue) }
    }

    @usableFromInline
    func _member<Member>(
      _ column: TableColumn<Values.QueryOutput, Member>
    ) -> TableColumn<Base, Member> {
      group._member(column)
    }

    @usableFromInline
    func _member<Member>(
      _ column: ColumnGroup<Values.QueryOutput, Member>
    ) -> UpdatesGroup<Base, Member> {
      UpdatesGroup<Base, Member>(group: group._member(column))
    }

    @usableFromInline
    mutating func _set(_ name: String, _ value: QueryFragment) {
      updates.append((name, value))
    }

    @usableFromInline
    mutating func _set<Member>(_ group: UpdatesGroup<Base, Member>) {
      updates.append(contentsOf: group.updates)
    }
  }
#endif
