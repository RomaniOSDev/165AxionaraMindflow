//
//  AppStorage.swift
//  165AxionaraMindflow
//

import Foundation
import SwiftUI
import Combine

@MainActor
final class AppProgressStore: ObservableObject {
    private enum Keys {
        static let hasSeenOnboarding = "app.hasSeenOnboarding"
        static let totalActivitiesPlayed = "app.totalActivitiesPlayed"
        static let totalStarsEarned = "app.totalStarsEarned"
        static let totalPlayTimeSeconds = "app.totalPlayTimeSeconds"
        static let streakCount = "app.streakCount"
        static let starsPerActivity = "app.starsPerActivity"
        static let unlockedLevels = "app.unlockedLevels"
        static let lastBrowsedActivity = "app.lastBrowsedActivity"
        static let lastBrowsedDifficulty = "app.lastBrowsedDifficulty"
    }

    private let defaults: UserDefaults

    @Published private(set) var hasSeenOnboarding: Bool
    @Published private(set) var totalActivitiesPlayed: Int
    @Published private(set) var totalStarsEarned: Int
    @Published private(set) var totalPlayTimeSeconds: Int
    @Published private(set) var streakCount: Int
    @Published private(set) var starsPerActivity: [String: [String: [Int]]]
    @Published private(set) var unlockedLevels: [String: [String: Int]]
    @Published private(set) var lastBrowsedActivityRaw: String?
    @Published private(set) var lastBrowsedDifficultyRaw: String?

    init(userDefaults: UserDefaults = .standard) {
        self.defaults = userDefaults
        hasSeenOnboarding = userDefaults.bool(forKey: Keys.hasSeenOnboarding)
        totalActivitiesPlayed = userDefaults.integer(forKey: Keys.totalActivitiesPlayed)
        totalStarsEarned = userDefaults.integer(forKey: Keys.totalStarsEarned)
        totalPlayTimeSeconds = userDefaults.integer(forKey: Keys.totalPlayTimeSeconds)
        streakCount = userDefaults.integer(forKey: Keys.streakCount)
        starsPerActivity = Self.decodeNestedInts(userDefaults.string(forKey: Keys.starsPerActivity))
        unlockedLevels = Self.decodeUnlocked(userDefaults.string(forKey: Keys.unlockedLevels))
        lastBrowsedActivityRaw = userDefaults.string(forKey: Keys.lastBrowsedActivity)
        lastBrowsedDifficultyRaw = userDefaults.string(forKey: Keys.lastBrowsedDifficulty)
        Self.ensureBaselineStructure(&starsPerActivity, &unlockedLevels)
    }

    var lastBrowsedActivity: ActivityIdentifier? {
        lastBrowsedActivityRaw.flatMap { ActivityIdentifier(rawValue: $0) }
    }

    var lastBrowsedDifficulty: DifficultyLevel? {
        lastBrowsedDifficultyRaw.flatMap { DifficultyLevel(rawValue: $0) }
    }

    func noteBrowsedLevelPicker(activity: ActivityIdentifier, difficulty: DifficultyLevel) {
        lastBrowsedActivityRaw = activity.rawValue
        lastBrowsedDifficultyRaw = difficulty.rawValue
        defaults.set(activity.rawValue, forKey: Keys.lastBrowsedActivity)
        defaults.set(difficulty.rawValue, forKey: Keys.lastBrowsedDifficulty)
    }

    private static func decodeNestedInts(_ raw: String?) -> [String: [String: [Int]]] {
        guard let raw, let data = raw.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([String: [String: [Int]]].self, from: data) else {
            return [:]
        }
        return decoded
    }

    private static func decodeUnlocked(_ raw: String?) -> [String: [String: Int]] {
        guard let raw, let data = raw.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([String: [String: Int]].self, from: data) else {
            return [:]
        }
        return decoded
    }

    private static func encodeToString<T: Encodable>(_ value: T) -> String? {
        guard let data = try? JSONEncoder().encode(value) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private static func ensureBaselineStructure(
        _ stars: inout [String: [String: [Int]]],
        _ unlocked: inout [String: [String: Int]]
    ) {
        let count = GameProgressLayout.levelsPerDifficulty
        for activity in ActivityIdentifier.allCases {
            let aid = activity.rawValue
            if stars[aid] == nil { stars[aid] = [:] }
            if unlocked[aid] == nil { unlocked[aid] = [:] }
            for difficulty in DifficultyLevel.allCases {
                let key = difficulty.rawValue
                if var row = stars[aid]?[key] {
                    if row.count < count {
                        row.append(contentsOf: Array(repeating: 0, count: count - row.count))
                    } else if row.count > count {
                        row = Array(row.prefix(count))
                    }
                    stars[aid]?[key] = row
                } else {
                    stars[aid]?[key] = Array(repeating: 0, count: count)
                }
                if unlocked[aid]?[key] == nil {
                    unlocked[aid]?[key] = 0
                }
                if let u = unlocked[aid]?[key], u >= count {
                    unlocked[aid]?[key] = GameProgressLayout.lastLevelIndex
                }
            }
        }
    }

    func clearStreakAfterFailure() {
        streakCount = 0
        defaults.set(0, forKey: Keys.streakCount)
    }

    func registerStreakAfterVictory() {
        streakCount += 1
        defaults.set(streakCount, forKey: Keys.streakCount)
    }

    func markOnboardingSeen() {
        hasSeenOnboarding = true
        defaults.set(true, forKey: Keys.hasSeenOnboarding)
    }

    func resetAll() {
        hasSeenOnboarding = false
        totalActivitiesPlayed = 0
        totalStarsEarned = 0
        totalPlayTimeSeconds = 0
        streakCount = 0
        starsPerActivity = [:]
        unlockedLevels = [:]
        Self.ensureBaselineStructure(&starsPerActivity, &unlockedLevels)
        defaults.removeObject(forKey: Keys.hasSeenOnboarding)
        defaults.removeObject(forKey: Keys.totalActivitiesPlayed)
        defaults.removeObject(forKey: Keys.totalStarsEarned)
        defaults.removeObject(forKey: Keys.totalPlayTimeSeconds)
        defaults.removeObject(forKey: Keys.streakCount)
        defaults.removeObject(forKey: Keys.starsPerActivity)
        defaults.removeObject(forKey: Keys.unlockedLevels)
        lastBrowsedActivityRaw = nil
        lastBrowsedDifficultyRaw = nil
        defaults.removeObject(forKey: Keys.lastBrowsedActivity)
        defaults.removeObject(forKey: Keys.lastBrowsedDifficulty)
        objectWillChange.send()
        NotificationCenter.default.post(name: .progressReset, object: nil)
    }

    func addPlayTime(seconds: Int) {
        let delta = max(0, seconds)
        guard delta > 0 else { return }
        totalPlayTimeSeconds += delta
        defaults.set(totalPlayTimeSeconds, forKey: Keys.totalPlayTimeSeconds)
    }

    func recordSessionPlayed() {
        totalActivitiesPlayed += 1
        defaults.set(totalActivitiesPlayed, forKey: Keys.totalActivitiesPlayed)
    }

    /// Call once when any level attempt finishes (win or loss).
    func recordLevelAttempt(sessionSeconds: Int) {
        recordSessionPlayed()
        addPlayTime(seconds: sessionSeconds)
    }

    func stars(for activity: ActivityIdentifier, difficulty: DifficultyLevel, levelIndex: Int) -> Int {
        let rows = starsPerActivity[activity.rawValue]?[difficulty.rawValue]
            ?? Array(repeating: 0, count: GameProgressLayout.levelsPerDifficulty)
        guard levelIndex >= 0, levelIndex < rows.count else { return 0 }
        return rows[levelIndex]
    }

    func isLevelUnlocked(activity: ActivityIdentifier, difficulty: DifficultyLevel, levelIndex: Int) -> Bool {
        let unlockedIndex = unlockedLevels[activity.rawValue]?[difficulty.rawValue] ?? 0
        return levelIndex <= unlockedIndex
    }

    func applyLevelVictory(
        activity: ActivityIdentifier,
        difficulty: DifficultyLevel,
        levelIndex: Int,
        earnedStars: Int
    ) {
        let clampedStars = min(3, max(0, earnedStars))
        guard clampedStars > 0 else { return }

        var activityMap = starsPerActivity[activity.rawValue] ?? [:]
        var row = activityMap[difficulty.rawValue] ?? Array(repeating: 0, count: GameProgressLayout.levelsPerDifficulty)
        guard levelIndex >= 0, levelIndex < row.count else { return }

        let previous = row[levelIndex]
        let best = max(previous, clampedStars)
        let delta = best - previous
        row[levelIndex] = best
        activityMap[difficulty.rawValue] = row
        starsPerActivity[activity.rawValue] = activityMap

        if delta > 0 {
            totalStarsEarned += delta
            defaults.set(totalStarsEarned, forKey: Keys.totalStarsEarned)
        }

        if best >= 1, levelIndex < GameProgressLayout.lastLevelIndex {
            var unlockMap = unlockedLevels[activity.rawValue] ?? [:]
            let currentTop = unlockMap[difficulty.rawValue] ?? 0
            let nextAllowed = max(currentTop, levelIndex + 1)
            unlockMap[difficulty.rawValue] = min(GameProgressLayout.lastLevelIndex, nextAllowed)
            unlockedLevels[activity.rawValue] = unlockMap
        }

        persistNestedCollections()
    }

    private func persistNestedCollections() {
        if let encodedStars = Self.encodeToString(starsPerActivity) {
            defaults.set(encodedStars, forKey: Keys.starsPerActivity)
        }
        if let encodedUnlock = Self.encodeToString(unlockedLevels) {
            defaults.set(encodedUnlock, forKey: Keys.unlockedLevels)
        }
    }

    var achievementFirstStar: Bool { totalStarsEarned >= 1 }
    var achievementTriviaNovice: Bool { totalActivitiesPlayed >= 5 }
    var achievementStarCollector: Bool { totalStarsEarned >= 25 }
    var achievementStarMaster: Bool { totalStarsEarned >= 75 }
    var achievementActivePlayer: Bool { totalActivitiesPlayed >= 25 }
    var achievementHundredPlays: Bool { totalActivitiesPlayed >= 100 }

    var achievementPerfectionist: Bool {
        for (_, difficulties) in starsPerActivity {
            for (_, row) in difficulties {
                if row.contains(3) { return true }
            }
        }
        return false
    }

    var hintUnlockedByStars: Bool { totalStarsEarned >= GameProgressLayout.minCareerStarsForHint }

    var achievementActivityMaster: Bool {
        let need = GameProgressLayout.levelsPerDifficulty
        for (_, difficulties) in starsPerActivity {
            for (_, row) in difficulties where row.count >= need {
                let slice = row.prefix(need)
                if slice.allSatisfy({ $0 == 3 }) { return true }
            }
        }
        return false
    }

    func formattedPlayTime() -> String {
        let total = max(0, totalPlayTimeSeconds)
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        return "\(hours)h \(minutes)m"
    }
}

struct AchievementDefinition: Identifiable {
    let id: String
    let title: String
    let description: String
    let systemImage: String
    let isUnlocked: (AppProgressStore) -> Bool

    static let all: [AchievementDefinition] = [
        AchievementDefinition(
            id: "first_star",
            title: "First Star",
            description: "Earned your first star in the game.",
            systemImage: "star.fill",
            isUnlocked: { $0.achievementFirstStar }
        ),
        AchievementDefinition(
            id: "trivia_novice",
            title: "Trivia Novice",
            description: "Completed five activities.",
            systemImage: "flag.checkered",
            isUnlocked: { $0.achievementTriviaNovice }
        ),
        AchievementDefinition(
            id: "star_collector",
            title: "Star Collector",
            description: "Earned 25 stars total.",
            systemImage: "sparkles",
            isUnlocked: { $0.achievementStarCollector }
        ),
        AchievementDefinition(
            id: "star_master",
            title: "Star Master",
            description: "Earned 75 stars total.",
            systemImage: "crown.fill",
            isUnlocked: { $0.achievementStarMaster }
        ),
        AchievementDefinition(
            id: "active_player",
            title: "Active Player",
            description: "Completed 25 activity sessions.",
            systemImage: "figure.run",
            isUnlocked: { $0.achievementActivePlayer }
        ),
        AchievementDefinition(
            id: "hundred_plays",
            title: "Hundred Plays",
            description: "Completed 100 activity sessions.",
            systemImage: "100.circle.fill",
            isUnlocked: { $0.achievementHundredPlays }
        ),
        AchievementDefinition(
            id: "perfectionist",
            title: "Perfectionist",
            description: "Earned 3 stars on any single level.",
            systemImage: "seal.fill",
            isUnlocked: { $0.achievementPerfectionist }
        ),
        AchievementDefinition(
            id: "activity_master",
            title: "Activity Master",
            description: "Got 3 stars on every level of one activity.",
            systemImage: "trophy.fill",
            isUnlocked: { $0.achievementActivityMaster }
        )
    ]
}
