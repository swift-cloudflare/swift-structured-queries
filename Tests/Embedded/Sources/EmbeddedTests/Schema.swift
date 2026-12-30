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
