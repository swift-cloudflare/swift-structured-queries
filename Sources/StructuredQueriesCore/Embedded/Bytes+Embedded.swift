#if hasFeature(Embedded)
  /// `UInt8` and nothing else.
  ///
  /// The Embedded Swift 6.4 compiler crashes when a value of a type with a conformance such as
  /// `extension [UInt8]: QueryBindable` is stored as `any QueryBindable`. It does not if the condition
  /// is a protocol.
  public protocol _Byte {}

  extension UInt8: _Byte {}

  extension Array where Element: _Byte {
    fileprivate var bytes: [UInt8] { unsafeBitCast(self, to: [UInt8].self) }
  }

  extension Array: _OptionalPromotable where Element: _Byte {}

  extension Array: QueryDecodable where Element: _Byte {
    public init(decoder: inout some QueryDecoder) throws {
      guard let result = try decoder.decode([UInt8].self)
      else { throw QueryDecodingError.missingRequiredColumn }
      self = unsafeBitCast(result, to: Self.self)
    }
  }

  extension Array: QueryRepresentable where Element: _Byte {}

  extension Array: QueryExpression where Element: _Byte {
    public typealias QueryValue = Self
  }

  extension Array: QueryBindable where Element: _Byte {
    public var queryBinding: QueryBinding { .blob(bytes) }
  }
#endif
