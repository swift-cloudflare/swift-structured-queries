import StructuredQueriesSQLite

@Table
struct RemindersList: Equatable {
  let id: Int
  var title = ""
  var color: String?
}

@Selection
struct Timestamps: Equatable {
  var createdAt: Int64
  var updatedAt: Int64?
}

enum Priority: Int, QueryBindable {
  case low = 1
  case medium
  case high
}

@Table
struct Reminder: Equatable {
  let id: Int
  var title = ""
  var isCompleted = false
  var priority: Priority?
  @Column("list_id")
  var listID: Int
  var token: [UInt8] = []
  var score = 0.0
  var timestamps: Timestamps

  static let incomplete = Self.where { !$0.isCompleted }
  static var recent: SelectOf<Reminder> { order { $0.timestamps.createdAt.desc() }.limit(10) }
}

@Table("reminder_tags")
struct ReminderTag {
  var reminderID: Int
  var tag: String
}

@Table
struct Metric {
  var name: String
  @Column(generated: .stored)
  let length: Int
}

@Selection
struct ListCount: Equatable {
  var title: String
  var count: Int
}

enum Parent: AliasName { static let aliasName = "parents" }

@Table
struct HighPriority {
  var id: Int
  var title: String
}

// A default scope, an optional group, a nested group, and a default whose type is not written.

@Selection
struct Point: Equatable {
  var x: Double
  var y: Double?
}

@Selection
struct Place: Equatable {
  var name: String
  var point: Point
}

@Table
struct Event: Equatable {
  static let all = Self.unscoped.where { !$0.isDeleted }.order { $0.id }

  let id: Int
  var isDeleted = false
  var priority = Priority.low
  var place: Place?
  var origin: Point

  static let urgent = Self.where { $0.priority.eq(Priority.high) }
}

@Table
struct Note {
  static let all = Self.where { !$0.isDeleted }

  let id: Int
  var eventID: Int
  var isDeleted = false
}
