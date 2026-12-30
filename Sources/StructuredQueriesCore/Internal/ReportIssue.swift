#if !canImport(IssueReporting)
  // IssueReporting needs Foundation, so it is not a dependency on WebAssembly.
  func reportIssue(_ message: @autoclosure () -> String) {
    #if DEBUG
      print("Issue: \(message())")
    #endif
  }
#endif
