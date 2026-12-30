import StructuredQueriesSQLite

#if !hasFeature(Embedded)
  import Foundation
#endif

enum Value {
  case null
  case integer(Int64)
  case real(Double)
  case text(String)
  case blob([UInt8])
}

struct Unexpected: Error {}

struct RowDecoder: QueryDecoder {
  let row: [Value]
  var index = 0

  init(_ row: [Value]) { self.row = row }

  private mutating func next() -> Value {
    defer { index += 1 }
    return row[index]
  }

  mutating func decode(_ columnType: [UInt8].Type) throws -> [UInt8]? {
    switch next() {
    case .null: nil
    case .blob(let bytes): bytes
    default: throw Unexpected()
    }
  }

  mutating func decode(_ columnType: Double.Type) throws -> Double? {
    switch next() {
    case .null: nil
    case .real(let real): real
    default: throw Unexpected()
    }
  }

  mutating func decode(_ columnType: Int64.Type) throws -> Int64? {
    switch next() {
    case .null: nil
    case .integer(let integer): integer
    default: throw Unexpected()
    }
  }

  mutating func decode(_ columnType: String.Type) throws -> String? {
    switch next() {
    case .null: nil
    case .text(let text): text
    default: throw Unexpected()
    }
  }

  mutating func decode(_ columnType: UInt64.Type) throws -> UInt64? {
    try decode(Int64.self).map { UInt64(bitPattern: $0) }
  }

  mutating func decode(_ columnType: Bool.Type) throws -> Bool? {
    try decode(Int64.self).map { $0 != 0 }
  }

  mutating func decode(_ columnType: Int.Type) throws -> Int? {
    try decode(Int64.self).map { Int($0) }
  }

  #if !hasFeature(Embedded)
    mutating func decode(_ columnType: Date.Type) throws -> Date? { throw Unexpected() }
    mutating func decode(_ columnType: UUID.Type) throws -> UUID? { throw Unexpected() }
  #endif
}
