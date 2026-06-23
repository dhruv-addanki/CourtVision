import SwiftUI

@main
struct CourtVisionApp: App {
    private let appEnvironment: AppEnvironment
    private let cvPipeline: CVPipeline
    private let aiInsightsService: any AIInsightsProviding

    @StateObject private var cameraService: CameraService
    @StateObject private var sessionViewModel: ShootSessionViewModel
    @StateObject private var playerProfileStore: PlayerProfileStore

    init() {
        let environment = AppEnvironment()
        let cameraService = CameraService()
        let pipeline: CVPipeline = environment.enableMockShotGeneration ? MockCVPipeline() : ShootaroundCVPipeline()
        _cameraService = StateObject(wrappedValue: cameraService)
        _sessionViewModel = StateObject(
            wrappedValue: ShootSessionViewModel(
                cameraService: cameraService,
                cvPipeline: pipeline,
                environment: environment
            )
        )
        _playerProfileStore = StateObject(wrappedValue: PlayerProfileStore())
        self.appEnvironment = environment
        self.cvPipeline = pipeline
        self.aiInsightsService = MockAIInsightsService()
    }

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                HomeView(
                    sessionViewModel: sessionViewModel,
                    cameraService: cameraService,
                    aiInsightsService: aiInsightsService,
                    environment: appEnvironment,
                    profileStore: playerProfileStore
                )
            }
        }
    }
}
