import SwiftUI
import SwiftData

@main
struct LessonHelperApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            LessonRecord.self,
            AudioSegment.self,
            Marker.self,
            QuickNote.self,
            LessonPhoto.self,
            TranscriptSegment.self,
            LessonPlan.self,
            TeachingPhase.self,
        ])
        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false
        )
        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(sharedModelContainer)
    }
}
