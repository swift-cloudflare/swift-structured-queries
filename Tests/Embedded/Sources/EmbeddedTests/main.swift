// Prints the SQL of many queries. `Scripts/test-embedded.sh` compares what this prints with and without
// Embedded Swift.

import StructuredQueriesSQLite

func show(_ name: String, _ query: QueryFragment) {
  let (sql, bindings) = query.prepare { _ in "?" }
  // Debug builds outside of tests, and release builds, separate clauses with spaces.
  print("\(name): \(sql)")
  if !bindings.isEmpty {
    print("  \(bindings.map { $0.debugDescription }.joined(separator: ", "))")
  }
}

func check(_ name: String, _ condition: Bool) {
  print("\(name): \(condition)")
}

let row = Reminder(
  id: 1, title: "Buy 'milk'", isCompleted: false, priority: .high, listID: 2, token: [1, 2, 255],
  score: 1.5, timestamps: Timestamps(createdAt: 10, updatedAt: nil))
let now: Int64 = 1_700_000_000_000

// MARK: SELECT

show("all", Reminder.all.query)
show("unscoped", Reminder.unscoped.query)
show("none", Reminder.none.query)
show("where", Reminder.where { $0.isCompleted && $0.id > 3 }.query)
show("where key path", Reminder.where(\.isCompleted).query)
show(
  "where and", Reminder.where { $0.title.like("%a%") }.where { $0.priority.eq(Priority.high) }.query
)
show("where if", Reminder.where { if row.id == 1 { $0.listID.in([1, 2, 3]) } }.query)
show("where or", Reminder.where { $0.id.eq(1) }.or(Reminder.where { $0.id.eq(2) }).query)
show("where not", (!Reminder.where { $0.id.eq(1) }).query)
show("find", Reminder.find(1).query)
show("find many", Reminder.find([1, 2]).query)
show("select one", Reminder.select { $0.id }.query)
show("select key path", Reminder.select(\.title).query)
show("select two", Reminder.select { ($0.id, $0.title) }.query)
show(
  "select ten",
  Reminder.select {
    (
      $0.id, $0.title, $0.isCompleted, $0.priority, $0.listID, $0.token, $0.score,
      $0.timestamps.createdAt, $0.timestamps.updatedAt, $0.id
    )
  }.query)
show("select group", Reminder.select { $0.timestamps }.query)
show(
  "select filtered",
  Reminder.where(\.isCompleted).select { ($0.id, $0.priority ?? Priority.low) }.query)
show("select nil", Reminder.where { $0.priority.is(nil) }.select(\.id).query)
show("distinct", Reminder.select(\.title).distinct().query)
show("order", Reminder.order(by: \.title).query)
show("order many", Reminder.order { ($0.priority.desc(nulls: .last), $0.title.asc()) }.query)
show("order if", Reminder.order { if row.id == 1 { $0.title.asc() } else { $0.id.desc() } }.query)
show("limit", Reminder.limit(5).offset(10).query)
show("limit expression", Reminder.limit { _ in 5 }.query)
show("count", Reminder.count().query)
show("count filter", Reminder.count { $0.isCompleted }.query)
show("count where", Reminder.where(\.isCompleted).count().query)
show(
  "group",
  Reminder.group(by: \.listID).having { $0.id.count() > 1 }.select { ($0.listID, $0.id.count()) }
    .query)
show("group many", Reminder.group { ($0.listID, $0.isCompleted) }.select { $0.score.sum() }.query)
show("scope", Reminder.incomplete.query)
show("scope member", Reminder.where { $0.id > 1 }.incomplete.query)
show("scope select", Reminder.recent.query)
show("scope chained", Reminder.order(by: \.id).incomplete.query)
show("static column", "\(Reminder.id), \(Reminder.title)")
show("rowid", Reminder.select { $0.rowid }.query)

// MARK: JOIN

show("join", Reminder.join(RemindersList.all) { $0.listID.eq($1.id) }.query)
show(
  "join select",
  Reminder.join(RemindersList.all) { $0.listID.eq($1.id) }.select { ($0.title, $1.title) }.query)
let openInList =
  Reminder
  .where { !$0.isCompleted }
  .join(RemindersList.where { $0.color.isNot(nil) }) { $0.listID.eq($1.id) }
  .where { $1.title.neq("x") }
show("join where", openInList.query)
let grouped =
  openInList
  .group { reminder, _ in reminder.id }
  .having { $0.id.count() > $1.id.count() }
show("join group", grouped.query)
let ordered = grouped.order { ($1.title, $0.id.desc()) }.limit(3)
show("join order", ordered.query)
show("join columns", ordered.select { ($0.id, $1.title.length()) }.query)
show("left join", RemindersList.leftJoin(Reminder.all) { $0.id.eq($1.listID) }.query)
show(
  "left join select",
  RemindersList
    .leftJoin(Reminder.all) { $0.id.eq($1.listID) }
    .select { ($0, $1) }.query)
show(
  "left join member",
  RemindersList
    .leftJoin(Reminder.all) { $0.id.eq($1.listID) }
    .where { $1.isCompleted.is(nil) }
    .select { ($1.title, $1.timestamps.createdAt, $1.priority) }.query)
show(
  "right join",
  RemindersList.rightJoin(Reminder.all) { $0.id.eq($1.listID) }.select { ($0.title, $1.id) }.query)
show("full join", RemindersList.fullJoin(Reminder.all) { $0.id.eq($1.listID) }.query)
show(
  "three tables",
  Reminder
    .join(RemindersList.all) { $0.listID.eq($1.id) }
    .leftJoin(ReminderTag.all) { $0.id.eq($2.reminderID) }
    .where { _, _, tag in tag.tag.isNot(nil) }
    .select { ($0.title, $1.title, $2.tag) }.query)
show("alias", Reminder.as(Parent.self).all.query)
show(
  "alias join",
  Reminder
    .join(Reminder.as(Parent.self).all) { $0.id.eq($1.listID) }
    .select { ($0.title, $1.title, $1.timestamps.updatedAt) }.query)
show(
  "alias left join", Reminder.leftJoin(Reminder.as(Parent.self).all) { $0.id.eq($1.listID) }.query)

// MARK: Default scopes

show("scoped", Event.all.query)
show("scoped where", Event.where { $0.id > 1 }.query)
show("scoped unscoped", Event.unscoped.where { $0.id > 1 }.query)
show("scoped join", Event.join(Note.all) { $0.id.eq($1.eventID) }.query)
show(
  "scoped join where",
  Event
    .where { $0.id > 1 }
    .join(Note.where { $0.id > 2 }) { $0.id.eq($1.eventID) }
    .select { ($0.id, $1.id) }.query)
show(
  "scoped left join",
  Reminder.leftJoin(Event.where { $0.id > 1 }) { $0.id.eq($1.id) }.select { ($0.id, $1.id) }.query)
show(
  "scoped right join",
  Reminder.rightJoin(Note.where { $0.id > 1 }) { $0.id.eq($1.id) }.select { ($0.id, $1.id) }.query)
show(
  "scoped full join",
  Reminder.fullJoin(Note.unscoped) { $0.id.eq($1.id) }.select { ($0.id, $1.id) }.query)
show("scoped join none", Reminder.join(Note.none) { $0.id.eq($1.id) }.query)
show(
  "scoped three",
  Reminder
    .join(RemindersList.all) { $0.listID.eq($1.id) }
    .join(Note.where { $0.id > 1 }) { $0.id.eq($2.eventID) }
    .select { ($0.id, $1.id, $2.id) }.query)
show("scoped member", Event.where { $0.id > 1 }.urgent.query)
show("scoped chained", Event.unscoped.order { $0.id }.urgent.query)
show("scoped count", Event.count().query)
show("scoped update", Event.update { $0.isDeleted = true }.query)
show("scoped delete", Event.where { $0.id > 1 }.delete().query)
show("scoped alias", Note.as(Parent.self).all.query)
show("scoped in", Reminder.where { $0.id.in(Note.select { $0.eventID }) }.query)

// MARK: Groups

let place = Place(name: "a", point: Point(x: 1, y: nil))
let event = Event(id: 1, place: place, origin: Point(x: 2, y: 3))
show("group insert", Event.insert { event }.query)
show("group insert nil", Event.insert { Event(id: 1, place: nil, origin: Point(x: 2, y: 3)) }.query)
show("group update row", Event.update(event).query)
show("group select", Event.select { ($0.place, $0.origin) }.query)
show("group select nested", Event.select { ($0.place.name, $0.place.point.y, $0.origin.x) }.query)
show("group where", Event.where { $0.place.name.eq("a") }.query)
show("group assign", Event.update { $0.origin = Point(x: 4, y: nil) }.query)
show("group assign member", Event.update { $0.origin.x = 5.0 }.query)
show("group alias", Event.as(Parent.self).all.select { ($0.place.point.x, $0.origin.y) }.query)
show(
  "group optional",
  Reminder.leftJoin(Event.unscoped) { $0.id.eq($1.id) }.select { ($1.place.name, $1.origin.x) }
    .query)
show("group row", "\(event)")

// MARK: Expressions

show(
  "functions",
  Reminder.select {
    (
      $0.title.lower(), $0.title.length(), $0.score.round(), $0.title.substr(1, 2),
      $0.priority.ifnull(Priority.low)
    )
  }.query)
show(
  "aggregates",
  Reminder.select {
    (
      $0.score.avg(), $0.score.max(), $0.id.min(), $0.title.groupConcat(", "),
      $0.id.count(distinct: true)
    )
  }.query)
show("arithmetic", Reminder.select { ($0.id + 1, $0.id * 2 - 3, -$0.id, $0.title + "!") }.query)
show("compare", Reminder.where { $0.id.between(1, and: 5) || $0.score >= 0.5 }.query)
show(
  "case",
  Reminder.select {
    Case($0.isCompleted).when(true, then: "done").when(false, then: "open").else("unknown")
  }.query)
show(
  "exists", RemindersList.where { list in Reminder.where { $0.listID.eq(list.id) }.exists() }.query)
show("subquery", Reminder.where { $0.listID.in(RemindersList.select(\.id)) }.query)
show(
  "scalar subquery",
  Reminder.where { $0.listID.eq(RemindersList.select { $0.id.max() ?? 0 }) }.query)
show("cast", Reminder.select { $0.id.cast(as: String.self) }.query)
show("collate", Reminder.order { $0.title.collate(.nocase) }.query)
show("bind", Reminder.where { $0.title.eq(#bind("x")) }.query)
show(
  "sql",
  #sql(
    "SELECT \(Reminder.columns) FROM \(Reminder.self) WHERE \(Reminder.id) = \(bind: 1)",
    as: Reminder.self
  ).query)
show("sql expression", Reminder.where { #sql("\($0.title) GLOB \(bind: "a*")") }.query)

// MARK: INSERT

show("insert row", Reminder.insert { row }.query)
show("insert rows", Reminder.insert { [row, row] }.query)
show(
  "insert draft",
  Reminder.insert {
    Reminder.Draft(title: "a", listID: 1, timestamps: Timestamps(createdAt: 1, updatedAt: 2))
  }.query)
show(
  "insert columns",
  Reminder.insert {
    ($0.title, $0.listID)
  } values: {
    ("a", 1)
  }.query)
show(
  "insert columns rows",
  Reminder.insert {
    ($0.title, $0.listID)
  } values: {
    ("a", 1)
    ("b", 2)
  }.query)
show(
  "insert column",
  RemindersList.insert {
    $0.title
  } values: {
    "a"
  }.query)
show(
  "insert loop",
  RemindersList.insert {
    $0.title
  } values: {
    for title in ["a", "b"] { title }
  }.query)
show(
  "insert generated",
  Metric.insert {
    ($0.name, $0.name)
  } values: {
    ("a", "b")
  }.query)
show(
  "insert expressions",
  Reminder.insert {
    ($0.title, $0.listID)
  } values: {
    ("a".lower(), 1 + 1)
  }.query)
show(
  "insert ignoring",
  Reminder.insert {
    row
  } onConflictDoUpdate: { _ in
  }.query)
show(
  "insert updating",
  Reminder.insert {
    row
  } onConflictDoUpdate: {
    $0.title += "!"
  }.query)
show(
  "insert conflict",
  Reminder.insert {
    ($0.id, $0.title)
  } values: {
    (1, "a")
  } onConflict: {
    $0.id
  } doUpdate: {
    $0.title = $1.title
  }.query)
show(
  "insert conflict where",
  Reminder.insert {
    ($0.id, $0.title)
  } values: {
    (1, "a")
  } onConflict: {
    ($0.id, $0.title)
  } where: {
    !$0.isCompleted
  } doUpdate: {
    $0.title = $1.title
    $0.timestamps.updatedAt = #bind(now)
  } where: { old, excluded in
    old.title.neq(excluded.title)
  }.query)
show(
  "insert select",
  RemindersList.insert {
    $0.title
  } select: {
    Reminder.select(\.title)
  }.query)
show(
  "insert select many",
  RemindersList.insert {
    ($0.id, $0.title)
  } select: {
    Reminder.where(\.isCompleted).select { ($0.id, $0.title) }
  }.query)
show(
  "insert select upsert",
  RemindersList.insert {
    ($0.id, $0.title)
  } select: {
    Reminder.select { ($0.id, $0.title) }
  } onConflict: {
    $0.id
  } doUpdate: {
    $0.title = $1.title
  }.query)
show(
  "insert select union",
  RemindersList.insert {
    $0.title
  } select: {
    Reminder.select(\.title).union(RemindersList.select(\.title))
  }.query)
show("insert default", Metric.insert().query)
show("upsert", Reminder.upsert { Reminder.Draft(row) }.query)
show("insert returning", Reminder.insert { row }.returning(\.id).query)
show("insert returning many", Reminder.insert { row }.returning { ($0.id, $0.title) }.query)
show("insert returning all", Reminder.insert { row }.returning(\.self).query)

// MARK: UPDATE and DELETE

show("update", Reminder.update { $0.isCompleted = true }.where { $0.id.eq(1) }.query)
show(
  "update many",
  Reminder.where(\.isCompleted).update {
    $0.title = "x"
    $0.score += 1
    $0.priority = #bind(nil)
    $0.timestamps.updatedAt = #bind(now)
    $0.isCompleted = !$0.isCompleted
  }.query)
show(
  "update expressions",
  Reminder.update {
    $0.listID = $0.listID + 1
    $0.title = $0.title.lower()
    $0.isCompleted = $0.title.like("a%")
    $0.score = $0.id.cast(as: Double.self)
    $0.token = $0.token
  }.query)
show(
  "update compound",
  Reminder.update {
    $0.listID += 1
    $0.listID -= $0.id
    $0.score *= 2
    $0.score /= 0.5
    $0.title += $0.title
    $0.isCompleted.toggle()
  }.query)
show("update nullable", RemindersList.update { $0.title = $0.color ?? "none" }.query)
show("update sql", Reminder.update { $0.score = #sql("random()") }.query)
show(
  "update case",
  Reminder.update {
    $0.title = Case($0.isCompleted).when(true, then: "done").else($0.title)
  }.query)
show(
  "update subquery", Reminder.update { $0.listID = RemindersList.select { $0.id.max() ?? 0 } }.query
)
show(
  "update group", Reminder.update { $0.timestamps = Timestamps(createdAt: 1, updatedAt: 2) }.query)
show("update row", Reminder.update(row).query)
show("update toggled", Reminder.find(1).update { $0.isCompleted.toggle() }.query)
show(
  "update returning", Reminder.update { $0.title = "x" }.returning { ($0.id, $0.priority) }.query)
show("delete", Reminder.delete().where { $0.id.eq(1) }.query)
show("delete where", Reminder.where(\.isCompleted).delete().query)
show("delete row", Reminder.delete(row).query)
show("delete returning", Reminder.find(1).delete().returning(\.id).query)

// MARK: Compounds

show("union", Reminder.select(\.title).union(RemindersList.select(\.title)).query)
show("union all", Reminder.select(\.title).union(all: true, RemindersList.select(\.title)).query)
show("intersect", Reminder.select(\.title).intersect(RemindersList.select(\.title)).query)
show(
  "with",
  With {
    Reminder.where { $0.priority.eq(Priority.high) }.select {
      HighPriority.Columns(id: $0.id, title: $0.title)
    }
  } query: {
    HighPriority.order(by: \.title)
  }.query)
show(
  "with join",
  With {
    Reminder.where { $0.priority.eq(Priority.high) }.select {
      HighPriority.Columns(id: $0.id, title: $0.title)
    }
  } query: {
    Reminder.join(HighPriority.all) { $0.id.eq($1.id) }
  }.query)
show(
  "selection",
  RemindersList
    .group(by: \.id)
    .leftJoin(Reminder.all) { $0.id.eq($1.listID) }
    .select { ListCount.Columns(title: $0.title, count: $1.id.count()) }.query)
show(
  "view",
  HighPriority.createTemporaryView(
    as: Reminder.where(\.isCompleted).select { HighPriority.Columns(id: $0.id, title: $0.title) }
  ).query)

// MARK: Decoding

func decoding<T: QueryRepresentable>(_ type: T.Type, _ values: [Value]) -> T.QueryOutput? {
  var decoder = RowDecoder(values)
  do {
    return try decoder.decode(type)
  } catch QueryDecodingError.missingRequiredColumn {
    print("  missing required column")
    return nil
  } catch {
    print("  another error")
    return nil
  }
}

let values: [Value] = [
  .integer(1), .text("Buy 'milk'"), .integer(0), .integer(3), .integer(2), .blob([1, 2, 255]),
  .real(1.5), .integer(10), .null,
]
check("decode row", decoding(Reminder.self, values) == row)
check("decode optional row", decoding(Reminder?.self, values) == .some(row))
check(
  "decode null row",
  decoding(Reminder?.self, Array(repeating: .null, count: values.count)) == .some(nil))
check(
  "decode selection",
  decoding(ListCount.self, [.text("a"), .integer(2)]) == ListCount(title: "a", count: 2))
check("decode missing", decoding(ListCount.self, [.text("a"), .null]) == nil)
check("decode overflow", decoding(Int8.self, [.integer(300)]) == nil)
do {
  // This has to throw, and not stop the program, on WebAssembly, where `UInt` has 32 bits.
  let value: UInt64 = 5_000_000_000
  var decoder = RowDecoder([.integer(Int64(value))])
  check("decode UInt", (try? UInt(decoder: &decoder)) == UInt(exactly: value))
}
check("decode raw value", decoding(Priority.self, [.integer(2)]) == .medium)
check("decode unknown raw value", decoding(Priority.self, [.integer(9)]) == nil)
let eventValues: [Value] = [.integer(1), .integer(0), .integer(1)]
check(
  "decode group",
  decoding(Event.self, eventValues + [.text("a"), .real(1), .null, .real(2), .real(3)]) == event)
check(
  "decode null group",
  decoding(Event.self, eventValues + [.null, .null, .null, .real(2), .real(3)])?.place == nil)
do {
  var decoder = RowDecoder([.integer(1), .text("a")] + values)
  let (id, title, reminder) = try decoder.decodeColumns((Int, String, Reminder).self)
  check("decode tuple", id == 1 && title == "a" && reminder == row)
}
