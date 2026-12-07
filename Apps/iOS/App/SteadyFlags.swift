import Foundation

/// Compile-time switches.
enum SteadyFlags {
    /// Set to `true` only once the repository is public (docs/design/SPECS.md § 6).
    static let showsSourceCodeLink = false
    /// Repository URL, shown in Settings › About when `showsSourceCodeLink` is `true`.
    static let sourceCodeURL: URL? = nil
}
