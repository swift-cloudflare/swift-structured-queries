#!/usr/bin/env python3
"""Generates the overloads that stand in for parameter packs in Embedded Swift.

Embedded Swift 6.4 cannot call a requirement of a protocol on the elements of a parameter pack, so
every function that takes a pack needs a version for each number of elements.

    python3 Scripts/generate-embedded-overloads.py

It formats what it writes with the 'swift format' of the toolchain.
"""

import subprocess
from pathlib import Path

# The largest number of columns that a tuple can have, and of tables in one 'SELECT'.
COLUMNS = 10
TABLES = 5
# The largest number of columns in one 'GROUP BY'.
GROUPED = 4

SOURCES = Path(__file__).parent.parent / "Sources"
out = []


def emit(text):
    out.append(text.strip("\n"))


def names(prefix, count):
    return [f"{prefix}{index}" for index in range(1, count + 1)]


def tuple_of(items):
    return items[0] if len(items) == 1 else f"({', '.join(items)})"


def joins(count):
    """The type of 'Joins' for a statement that joins this many tables."""
    return "()" if count == 0 else tuple_of(names("J", count))


def generics(*groups):
    items = [item for group in groups for item in group]
    return f"<{', '.join(items)}>" if items else ""


def constrained(items, constraint):
    return [f"{item}: {constraint}" for item in items]


def fragments(items):
    return ", ".join(f"{item}.queryFragment" for item in items)


def concatenated(columns):
    """All names of the columns, without a chain of '+', which takes the compiler too long."""
    if len(columns) == 1:
        return f"{columns[0]}._names"
    return f"[{', '.join(f'{x}._names' for x in columns)}].flatMap {{ $0 }}"


def select_overloads():
    emit("// MARK: - SELECT")
    for owner in ["Table", "Where"]:
        columns = "TableColumns" if owner == "Table" else "From.TableColumns"
        source = "Self" if owner == "Table" else "From"
        static = "static " if owner == "Table" else ""
        target = "Where()" if owner == "Table" else "asSelect()"
        members = []
        for count in range(2, COLUMNS + 1):
            c = names("C", count)
            values = tuple_of([f"{x}.QueryValue" for x in c])
            requirements = ", ".join(f"{x}.QueryValue: QueryRepresentable" for x in c)
            members.append(
                f"""
  public {static}func select{generics(constrained(c, "QueryExpression"))}(
    _ selection: ({columns}) -> {tuple_of(c)}
  ) -> Select<{values}, {source}, ()>
  where {requirements} {{
    {target}.select(selection)
  }}"""
            )
        for count in range(2, GROUPED + 1):
            g = names("G", count)
            members.append(
                f"""
  public {static}func group{generics(constrained(g, "QueryExpression"))}(
    by grouping: ({columns}) -> {tuple_of(g)}
  ) -> SelectOf<{source}> {{
    {target}.group(by: grouping)
  }}"""
            )
        for kind, left, right in JOINS:
            self_type = f"{source}._Optionalized" if left else source
            other = "F._Optionalized" if right else "F"
            members.append(
                f"""
  public {static}func {kind}<F: Table>(
    _ other: some SelectStatement<(), F, ()>,
    on constraint: (({columns}, F.TableColumns)) -> some QueryExpression<Bool>
  ) -> Select<(), {self_type}, {other}> {{
    {target if owner == "Where" else "Where<Self>()"}.{kind}(other, on: constraint)
  }}"""
            )
        emit(f"extension {owner} {{" + "\n".join(members) + "\n}")

    for joined in range(0, TABLES):
        # The compiler does not accept a generic parameter that is always equal to 'Joins'.
        tables = ["Joins"] if joined == 1 else names("J", joined)
        where_joins = "Joins: Table" if joined == 1 else f"Joins == {joins(joined)}"
        table_generics = [] if joined == 1 else constrained(tables, "Table")
        parameters = ", ".join(["From.TableColumns"] + [f"{t}.TableColumns" for t in tables])
        arguments = ", ".join(["From.columns"] + [f"{t}.columns" for t in tables])
        placeholders = ", ".join("_" for _ in range(joined + 1))
        members = []
        # The versions for one column of one table are in 'Statements+Embedded.swift'.
        for count in range(1 if joined else 2, COLUMNS + 1):
            c = names("C", count)
            values = tuple_of([f"{x}.QueryValue" for x in c])
            requirements = ", ".join(f"{x}.QueryValue: QueryRepresentable" for x in c)
            pattern = "let c1" if count == 1 else f"let ({', '.join(x.lower() for x in c)})"
            members.append(
                f"""
  public func select{generics(table_generics, constrained(c, "QueryExpression"))}(
    _ selection: ({parameters}) -> {tuple_of(c)}
  ) -> Select<{values}, From, Joins>
  where Columns == (), {where_joins}, {requirements} {{
    _select {{
      {pattern} = selection({arguments})
      return [{fragments([x.lower() for x in c])}]
    }}
  }}"""
            )
        if joined:
            members.append(
                f"""
  @_disfavoredOverload
  public func `where`{generics(table_generics)}(
    _ predicate: ({parameters}) -> some QueryExpression<some _OptionalPromotable<Bool?>>
  ) -> Self
  where {where_joins} {{
    _where([predicate({arguments}).queryFragment])
  }}"""
            )
        members.append(
            f"""
  public func `where`{generics(table_generics)}(
    @QueryFragmentBuilder<Bool> _ predicate: ({parameters}) -> [QueryFragment]
  ) -> Self
  where {where_joins} {{
    _where(predicate({arguments}))
  }}

  @_disfavoredOverload
  public func having{generics(table_generics)}(
    _ predicate: ({parameters}) -> some QueryExpression<some _OptionalPromotable<Bool?>>
  ) -> Self
  where {where_joins} {{
    _having([predicate({arguments}).queryFragment])
  }}

  public func having{generics(table_generics)}(
    @QueryFragmentBuilder<Bool> _ predicate: ({parameters}) -> [QueryFragment]
  ) -> Self
  where {where_joins} {{
    _having(predicate({arguments}))
  }}

  public func order{generics(table_generics)}(
    @QueryFragmentBuilder<()> by ordering: ({parameters}) -> [QueryFragment]
  ) -> Self
  where {where_joins} {{
    _order(ordering({arguments}))
  }}

  public func limit{generics(table_generics)}(
    @QueryFragmentBuilder<Int> _ maxLength: ({parameters}) -> [QueryFragment]
  ) -> Self
  where {where_joins} {{
    _limited(maxLength({arguments}).last)
  }}

  public func offset{generics(table_generics)}(
    @QueryFragmentBuilder<Int> _ offset: ({parameters}) -> [QueryFragment]
  ) -> Self
  where {where_joins} {{
    _offsetted(offset({arguments}).last)
  }}

  public func count{generics(table_generics)}(
    filter: (({parameters}) -> any QueryExpression<Bool>)? = nil
  ) -> Select<Int, From, Joins>
  where Columns == (), {where_joins} {{
    let filter = filter?({arguments})
    return _select {{
      [AggregateFunctionExpression<Int>("count", ["*"], filter: filter?.queryFragment).queryFragment]
    }}
  }}"""
        )
        if joined > 0:
            members.append(
                f"""
  public func selectStar{generics(table_generics)}() -> Select<{tuple_of(["From"] + tables)}, From, Joins>
  where Columns == (), {where_joins} {{
    Select<{tuple_of(["From"] + tables)}, From, Joins>(clauses: clauses)
  }}"""
            )
        for count in range(1 if joined else 2, GROUPED + 1):
            g = names("G", count)
            pattern = "let g1" if count == 1 else f"let ({', '.join(x.lower() for x in g)})"
            members.append(
                f"""
  public func group{generics(table_generics, constrained(g, "QueryExpression"))}(
    by grouping: ({parameters}) -> {tuple_of(g)}
  ) -> Self
  where {where_joins} {{
    {pattern} = grouping({arguments})
    return _group([{fragments([x.lower() for x in g])}])
  }}"""
            )
        if joined + 1 < TABLES:
            for kind, left, right in JOINS:
                before = [f"{t}._Optionalized" if left else t for t in tables]
                source = "From._Optionalized" if left else "From"
                result = tuple_of(before + ["F._Optionalized" if right else "F"])
                members.append(
                    f"""
  public func {kind}{generics(table_generics, ["F: Table"])}(
    _ other: some SelectStatement<(), F, ()>,
    on constraint: (({parameters}, F.TableColumns)) -> some QueryExpression<Bool>
  ) -> Select<(), {source}, {result}>
  where Columns == (), {where_joins} {{
    _join({OPERATORS[kind]}, other, on: constraint(({arguments}, F.columns)))
  }}"""
                )
        emit(
            f"// {joined + 1} table{'s' if joined else ''}\n"
            "extension Select where From: Table {" + "\n".join(members) + "\n}"
        )


# The function, and whether it makes the tables on the left and on the right optional.
JOINS = [
    ("join", False, False),
    ("leftJoin", False, True),
    ("rightJoin", True, False),
    ("fullJoin", True, True),
]
OPERATORS = {"join": "nil", "leftJoin": ".left", "rightJoin": ".right", "fullJoin": ".full"}


def builder_overloads():
    emit("// MARK: - Builders")
    members = []
    for count in range(1, COLUMNS + 1):
        c = names("C", count)
        access = ["expression"] if count == 1 else [f"expression.{i}" for i in range(count)]
        members.append(
            f"""
  public static func buildExpression{generics(constrained(c, "QueryExpression"))}(
    _ expression: {tuple_of(c)}
  ) -> [QueryFragment] {{
    [{fragments(access)}]
  }}"""
        )
    emit("extension QueryFragmentBuilder<()> {" + "\n".join(members) + "\n}")

    members = []
    for count in range(1, COLUMNS + 1):
        c = names("C", count)
        access = ["columns"] if count == 1 else [f"columns.{i}" for i in range(count)]
        members.append(
            f"""
  public static func buildExpression{generics(constrained(c, "_TableColumnExpression"))}(
    _ columns: {tuple_of(c)}
  ) -> [String] {{
    {concatenated(access)}
  }}"""
        )
    emit(
        "/// Collects the names of columns.\n@resultBuilder\npublic enum _ColumnNamesBuilder {"
        + "\n".join(members)
        + "\n\n  public static func buildBlock(_ component: [String]) -> [String] {\n    component\n  }\n}"
    )

    members = []
    for count in range(2, COLUMNS + 1):
        v = names("V", count)
        access = [f"expression.{i}" for i in range(count)]
        values = tuple_of([f"{x}.QueryValue" for x in v])
        requirements = ", ".join(f"{x}.QueryValue: QueryRepresentable" for x in v)
        bound = ", ".join(
            f"{x}(queryOutput: expression.{i}).queryFragment" for i, x in enumerate(v)
        )
        members.append(
            f"""
  @_disfavoredOverload
  public static func buildExpression{generics(constrained(v, "QueryExpression"))}(
    _ expression: {tuple_of(v)}
  ) -> ValuesRows<Value>
  where Value == {values}, {requirements} {{
    ValuesRows(rows: [[{fragments(access)}]])
  }}

  public static func buildExpression{generics(constrained(v, "QueryRepresentable & QueryBindable"))}(
    _ expression: {tuple_of([f"{x}.QueryOutput" for x in v])}
  ) -> ValuesRows<Value>
  where Value == {tuple_of(v)} {{
    ValuesRows(rows: [[{bound}]])
  }}"""
        )
    emit("extension InsertValuesBuilder {" + "\n".join(members) + "\n}")


def insert_overloads():
    emit("// MARK: - INSERT")
    update_forms = [
        ("Self", "(inout Updates<Self>, Excluded) -> Void", "(TableColumns, Excluded)", "updates", "updateFilter(columns, Excluded.QueryValue.columns)", "_, _"),
        ("Self", "(inout Updates<Self>) -> Void", "(TableColumns)", "{ row, _ in updates(&row) }", "updateFilter(columns)", "_"),
    ]
    members = []
    for count in range(0, COLUMNS + 1):
        v = names("V", count)
        if count == 0:
            head = "_ columns: (TableColumns) -> TableColumns = { $0 },"
            column_names = "TableColumns.writableColumns.map { $0.name }"
            value_type = "Self"
        else:
            head = f"_ columns: (TableColumns) -> {tuple_of(v)},"
            pattern = "let v1" if count == 1 else f"let ({', '.join(x.lower() for x in v)})"
            column_names = concatenated([x.lower() for x in v])
            value_type = tuple_of([f"{x}.Value" for x in v])
        prefix = "" if count == 0 else f"\n    {pattern} = columns(Self.columns)"
        ret = "" if count == 0 else "return "
        sources = [
            (
                f"@InsertValuesBuilder<{value_type}> values: () -> ValuesRows<{value_type}>,",
                "rows: values().rows",
            )
        ]
        if count:
            sources.append(
                (
                    f"select selection: () -> some PartialSelectStatement<{value_type}>,",
                    "select: selection()",
                )
            )
        for source, source_argument in sources:
            for index, (_, update, filter_parameters, update_argument, filter_call, blanks) in enumerate(update_forms):
                if count > 0:  # The versions for a whole row are in 'Insert.swift'.
                    default = " = nil" if index == 1 else ""
                    updates_value = (
                        "updates"
                        if index == 0
                        else "updates.map { updates in { row, _ in updates(&row) } }"
                    )
                    members.append(
                        f"""
  public static func insert{generics(constrained(v, "_TableColumnExpression"))}(
    {head}
    {source}
    onConflictDoUpdate updates: ({update})?{default},
    @QueryFragmentBuilder<Bool>
    where updateFilter: {filter_parameters} -> [QueryFragment] = {{ {blanks} in [] }}
  ) -> InsertOf<Self> {{{prefix}
    {ret}_insert(
      columnNames: {column_names},
      {source_argument},
      doUpdate: {updates_value},
      updateFilter: {filter_call.replace("columns,", "Self.columns,").replace("(columns)", "(Self.columns)")}
    )
  }}"""
                    )
                default = " = { _, _ in }" if index == 0 else ""
                members.append(
                    f"""
  public static func insert{generics(constrained(v, "_TableColumnExpression"))}(
    {head}
    {source}
    @_ColumnNamesBuilder onConflict conflictTargets: (TableColumns) -> [String],
    @QueryFragmentBuilder<Bool>
    where targetFilter: (TableColumns) -> [QueryFragment] = {{ _ in [] }},
    doUpdate updates: {update}{default},
    @QueryFragmentBuilder<Bool>
    where updateFilter: {filter_parameters} -> [QueryFragment] = {{ {blanks} in [] }}
  ) -> InsertOf<Self> {{{prefix}
    return withoutActuallyEscaping(updates) {{ updates in
      _insert(
        columnNames: {column_names},
        {source_argument},
        onConflict: conflictTargets(Self.columns),
        where: targetFilter(Self.columns),
        doUpdate: {update_argument},
        updateFilter: {filter_call.replace("columns,", "Self.columns,").replace("(columns)", "(Self.columns)")}
      )
    }}
  }}"""
                )
    emit("extension Table {" + "\n".join(members) + "\n}")


def other_overloads():
    emit("// MARK: - Others")
    members = []
    for count in range(2, COLUMNS + 1):
        t = names("T", count)
        decoded = ", ".join(f"{x}(decoder: &self).queryOutput" for x in t)
        members.append(
            f"""
  @inlinable
  public mutating func decodeColumns{generics(constrained(t, "QueryRepresentable"))}(
    _ columnTypes: {tuple_of(t)}.Type
  ) throws -> {tuple_of([f"{x}.QueryOutput" for x in t])} {{
    try ({decoded})
  }}"""
        )
    emit("extension QueryDecoder {" + "\n".join(members) + "\n}")

    # '$0.count += 1' has two meanings here: 'SQLQueryExpression.+=', and '+=' of the standard library on an
    # 'Int' that 'Updates' could take. The compiler stops at the second one, unless the first one is not
    # generic either.
    integers = [f"{sign}Int{bits}" for sign in ["", "U"] for bits in ["", "8", "16", "32", "64"]]
    integers.remove("UInt")
    operators = {"String": ["+"]}
    operators |= {t: ["+", "-", "*", "/", "&", "|", "<<", ">>"] for t in integers}
    operators |= {t: ["+", "-", "*", "/"] for t in ["Double", "Float"]}
    for value, symbols in operators.items():
        members = [
            f"""
  public static func {symbol}= (lhs: inout Self, rhs: {value}) {{
    lhs = Self(lhs {symbol} rhs)
  }}"""
            for symbol in symbols
        ]
        emit(f"extension SQLQueryExpression<{value}> {{" + "\n".join(members) + "\n}")

    functions = []
    aggregates = []
    for count in range(1, 5):
        a = names("Argument", count)
        parameters = ",\n    ".join(f"_ argument{i}: {x}" for i, x in enumerate(a, 1))
        arguments = ", ".join(f"argument{i}.queryFragment" for i in range(1, count + 1))
        functions.append(
            f"""
  package init{generics(constrained(a, "QueryExpression"))}(
    _ name: QueryFragment,
    {parameters}
  ) {{
    self.init(name: name, arguments: [{arguments}])
  }}"""
        )
        aggregates.append(
            f"""
  public init{generics(constrained(a, "QueryExpression"))}(
    _ name: String,
    distinct isDistinct: Bool = false,
    {parameters},
    order: (some QueryExpression)? = Bool?.none,
    filter: (some QueryExpression<Bool>)? = Bool?.none
  ) {{
    self.init(
      QueryFragment(quote: name),
      isDistinct: isDistinct,
      [{arguments}],
      order: order?.queryFragment,
      filter: filter?.queryFragment
    )
  }}"""
        )
    emit("extension QueryFunction {" + "\n".join(functions) + "\n}")
    emit("extension AggregateFunctionExpression {" + "\n".join(aggregates) + "\n}")

    for joined in range(1, TABLES):
        tables = names("J", joined)
        base = f"Select<{tuple_of(['S.From'] + tables)}, S.From, {joins(joined)}>"
        emit(
            f"""
extension With {{
  public init{generics(["S: SelectStatement"], constrained(tables, "Table"))}(
    @CommonTableExpressionBuilder _ ctes: () -> [CommonTableExpressionClause],
    query statement: () -> S
  )
  where S.QueryValue == (), S.Joins == {joins(joined)}, Base == {base} {{
    self.init(ctes: ctes(), statement: statement())
  }}
}}"""
        )


def returning_overloads():
    for statement, table in [("Delete", "From"), ("Insert", "Into"), ("Update", "From")]:
        members = [
            f"""
  // This also takes a key path, such as '\\.id'. See 'Statements+Embedded.swift' of the core module.
  @_transparent
  public func returning<C: QueryRepresentable & QueryBindable>(
    _ selection: ({table}.TableColumns) -> TableColumn<{table}, C>
  ) -> {statement}<{table}, C> {{
    _returningColumn(selection({table}.columns))
  }}

  @_transparent
  public func returning(
    _ selection: ({table}.TableColumns) -> {table}.TableColumns
  ) -> {statement}<{table}, {table}> {{
    _returningAll(selection({table}.columns))
  }}

  @usableFromInline
  func _returningColumn<C>(_ column: TableColumn<{table}, C>) -> {statement}<{table}, C> {{
    _returning([column.returningFragment])
  }}

  @usableFromInline
  func _returningAll(_: {table}.TableColumns) -> {statement}<{table}, {table}> {{
    _returning({table}.TableColumns.allColumns.map {{ $0._decoding("\\(quote: $0.name)") }})
  }}"""
        ]
        for count in range(2, COLUMNS + 1):
            c = names("C", count)
            columns = tuple_of([f"TableColumn<{table}, {x}>" for x in c])
            returned = ", ".join(f"{x.lower()}.returningFragment" for x in c)
            members.append(
                f"""
  public func returning{generics(constrained(c, "QueryRepresentable & QueryBindable"))}(
    _ selection: ({table}.TableColumns) -> {columns}
  ) -> {statement}<{table}, {tuple_of(c)}> {{
    let ({', '.join(x.lower() for x in c)}) = selection({table}.columns)
    return _returning([{returned}])
  }}"""
            )
        emit(f"extension {statement} {{" + "\n".join(members) + "\n}")


def write(path, header=""):
    body = "\n\n".join(out)
    body = "\n".join(f"  {line}" if line.strip() else "" for line in body.split("\n"))
    path.parent.mkdir(exist_ok=True)
    path.write_text(
        "// Generated by Scripts/generate-embedded-overloads.py. Do not edit.\n\n"
        f"#if hasFeature(Embedded)\n{header}{body}\n#endif\n"
    )
    subprocess.run(["swift", "format", "--in-place", str(path)], check=True)
    out.clear()


select_overloads()
builder_overloads()
insert_overloads()
other_overloads()
write(SOURCES / "StructuredQueriesCore/Embedded/Overloads+Embedded.swift")

returning_overloads()
write(
    SOURCES / "StructuredQueriesSQLiteCore/Embedded/Returning+Embedded.swift",
    "  public import StructuredQueriesCore\n\n",
)
