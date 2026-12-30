#if !canImport(IssueReporting)
  // IssueReporting needs Foundation, so it is not a dependency on WebAssembly.
  package func reportIssue(_ message: @autoclosure () -> String) {
    print("Issue: \(message())")
  }
#endif
