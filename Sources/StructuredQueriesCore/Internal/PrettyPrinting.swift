#if !hasFeature(Embedded)
  import Foundation
#endif

#if DEBUG && canImport(IssueReporting)
  public import IssueReporting
#endif

extension QueryFragment {
  @inlinable
  @inline(__always)
  package static var newlineOrSpace: Self {
    #if DEBUG && canImport(IssueReporting)
      return isTesting ? "\n" : " "
    #else
      return " "
    #endif
  }

  @inlinable
  @inline(__always)
  package static var newline: Self {
    #if DEBUG && canImport(IssueReporting)
      return isTesting ? "\n" : ""
    #else
      return ""
    #endif
  }

  #if !DEBUG || !canImport(IssueReporting)
    @inlinable
    @inline(__always)
  #endif
  package func indented() -> Self {
    #if DEBUG && canImport(IssueReporting)
      guard isTesting else { return self }
      var query = self
      query.segments.insert(.sql("  "), at: 0)
      for index in query.segments.indices {
        switch query.segments[index] {
        case .sql(let sql):
          query.segments[index] = .sql(sql.replacing("\n", with: "\n  "))
        case .binding, .identifier:
          continue
        }
      }
      return query
    #else
      return self
    #endif
  }
}
