import SwiftUI

@main
struct SurvivalBattleRoyaleApp: App {
    @StateObject private var profile = PlayerProfile()
    var body: some Scene {
        WindowGroup {
            MainMenuView().environmentObject(profile).preferredColorScheme(.dark)
        }
    }
}

final class PlayerProfile: ObservableObject {
    @Published var totalKills = UserDefaults.standard.integer(forKey: "totalKills") { didSet { UserDefaults.standard.set(totalKills, forKey: "totalKills") } }
    @Published var matchesPlayed = UserDefaults.standard.integer(forKey: "matchesPlayed") { didSet { UserDefaults.standard.set(matchesPlayed, forKey: "matchesPlayed") } }
    @Published var wins = UserDefaults.standard.integer(forKey: "wins") { didSet { UserDefaults.standard.set(wins, forKey: "wins") } }
}
