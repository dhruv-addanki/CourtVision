import Foundation

/// Simple container for runtime configuration and feature flags.
struct AppEnvironment {
    var apiBaseURL: URL? = nil
    var enableMockShotGeneration: Bool = false
    #if DEBUG
    var enableDebugCapture: Bool = true
    #else
    var enableDebugCapture: Bool = false
    #endif
    var environmentName: String = "Development"
}
