#if !hasFeature(Embedded)
  public import Foundation
#endif

/// A type that enumerates the values that can be bound to the parameters of a SQL statement.
public enum QueryBinding: Hashable, Sendable {
  /// A value that should be bound to a statement as bytes.
  case blob([UInt8])

  /// A value that should be bound to a statement as a Boolean.
  case bool(Bool)

  /// A value that should be bound to a statement as a double.
  case double(Double)

  #if !hasFeature(Embedded)
    /// A value that should be bound to a statement as a date.
    case date(Date)
  #endif

  /// A value that should be bound to a statement as an integer.
  case int(Int64)

  /// A value that should be bound to a statement as `NULL`.
  case null

  /// A value that should be bound to a statement as a string.
  case text(String)

  /// A value that should be bound to a statement as an unsigned integer.
  case uint(UInt64)

  #if !hasFeature(Embedded)
    /// A value that should be bound to a statement as a unique identifier.
    case uuid(UUID)
  #endif

  /// An error describing why a value cannot be bound to a statement.
  case invalid(QueryBindingError)

  @_disfavoredOverload
  public static func invalid(_ error: any Error) -> Self {
    .invalid(QueryBindingError(underlyingError: error))
  }
}

/// A type that wraps errors encountered when trying to bind a value to a statement.
public struct QueryBindingError: Error, Hashable {
  public let underlyingError: any Error
  public init(underlyingError: any Error) {
    self.underlyingError = underlyingError
  }
  public static func == (lhs: Self, rhs: Self) -> Bool { true }
  public func hash(into hasher: inout Hasher) {}
}

extension QueryBinding: CustomDebugStringConvertible {
  public var debugDescription: String {
    switch self {
    case .blob(let blob):
      return String(decoding: blob, as: UTF8.self)
        .debugDescription
        .dropLast()
        .dropFirst()
        .quoted(.text)
    case .bool(let bool):
      return bool ? "1" : "0"
    #if !hasFeature(Embedded)
      case .date(let date):
        return date.iso8601String.quoted(.text)
    #endif
    case .double(let double):
      return "\(double)"
    case .int(let int):
      return "\(int)"
    case .null:
      return "NULL"
    case .text(let text):
      return text.quoted(.text)
    case .uint(let uint):
      return "\(uint)"
    #if !hasFeature(Embedded)
      case .uuid(let uuid):
        return uuid.uuidString.lowercased().quoted(.text)
    #endif
    case .invalid(let error):
      #if !hasFeature(Embedded)
        return "<invalid: \(error.underlyingError.localizedDescription)>"
      #else
        return "<invalid>"
      #endif
    }
  }
}
