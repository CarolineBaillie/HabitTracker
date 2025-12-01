import Foundation
import FirebaseFirestore

struct TaskItem: Codable {
    let id: String
    var task: String
    var isActive: Bool
}

struct ArticleData {
    let title: String
    let description: String
    let url: String
}

struct YouTubeVideo {
    let videoId: String
    let title: String
    let description: String
    let duration: Int
}

struct WordOfTheDay: Codable {
    let word: String
    let definitions: [WordDefinition]
}

struct WordDefinition: Codable {
    let partOfSpeech: String
    let text: String
}

struct BadgeItem {
    let id: String
    let badge: String
    let desc: String
    let image: String
}

struct ShopItem {
    let id: String
    let item: String
    let cost: Int
    let themeKey: String
}

struct UserItem {
    let id: String
    let item: String
    let cost: Int
    let themeKey: String
    var isActive: Bool
}

class TaskStore {
    static let shared = TaskStore()
    
    private let firestore = Firestore.firestore()
    private var listener: ListenerRegistration?
    private(set) var userId: String?
    
    // In-memory cache
    private(set) var allTasks: [TaskItem] = []
    
    // Streak cache
    private var taskStreaks: [String: Int] = [:]
    private var totalStreak: Int = 0
    private var streakCacheDate: Date? = nil
    
    // Simple disk cache using JSON (for fast app start)
    private var cacheURL: URL {
        let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        return dir.appendingPathComponent("task_cache.json")
    }
    
    private var streakCacheURL: URL {
        let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        return dir.appendingPathComponent("streak_cache.json")
    }
    
    private init() {}
    
    func startObserving(userId: String) {
        stopObserving()
        self.userId = userId
        loadFromCache()
        let collection = firestore.collection("Users").document(userId).collection("myTasks")
        listener = collection.addSnapshotListener { [weak self] snapshot, error in
            guard let self = self else { return }
            if let error = error {
                print("TaskStore snapshot error: \(error)")
                return
            }
            let tasks = snapshot?.documents.map { doc -> TaskItem in
                let data = doc.data()
                let title = data["task"] as? String ?? ""
                let active = data["isActive"] as? Bool ?? false
                return TaskItem(id: doc.documentID, task: title, isActive: active)
            } ?? []
            self.allTasks = tasks.sorted { $0.task.localizedCaseInsensitiveCompare($1.task) == .orderedAscending }
            self.persistToCache()
            NotificationCenter.default.post(name: .tasksUpdated, object: nil)
        }
    }
    
    func stopObserving() {
        listener?.remove()
        listener = nil
        userId = nil
        allTasks = []
        NotificationCenter.default.post(name: .tasksUpdated, object: nil)
    }
    
    func setTaskActive(taskId: String, isActive: Bool, completion: ((Error?) -> Void)? = nil) {
        guard let userId = userId else { completion?(nil); return }
        firestore.collection("Users").document(userId).collection("myTasks").document(taskId)
            .setData(["isActive": isActive], merge: true) { [weak self] error in
                if error == nil {
                    if let index = self?.allTasks.firstIndex(where: { $0.id == taskId }) {
                        self?.allTasks[index].isActive = isActive
                        self?.persistToCache()
                        // Invalidate streak cache when task active state changes
                        self?.invalidateStreakCache()
                        NotificationCenter.default.post(name: .tasksUpdated, object: nil)
                    }
                }
                completion?(error)
            }
    }
    
    func activeTasks() -> [TaskItem] {
        return allTasks.filter { $0.isActive }
    }
    
    private func loadFromCache() {
        do {
            let data = try Data(contentsOf: cacheURL)
            let cached = try JSONDecoder().decode([TaskItem].self, from: data)
            self.allTasks = cached
        } catch {
        }
    }
    
    private func persistToCache() {
        do {
            let data = try JSONEncoder().encode(allTasks)
            try data.write(to: cacheURL, options: .atomic)
        } catch {
            print("TaskStore cache write error: \(error)")
        }
    }
}

extension Notification.Name {
    static let tasksUpdated = Notification.Name("tasksUpdated")
    static let streaksUpdated = Notification.Name("streaksUpdated")
    static let allTasksCompleted = Notification.Name("allTasksCompleted")
    static let randomBonusXP = Notification.Name("randomBonusXP")
    static let themeChanged = Notification.Name("themeChanged")
    static let badgeUnlocked = Notification.Name("badgeUnlocked")
}

// Date Response Helpers
extension TaskStore {
    // Format date as mm-dd-yyyy for use as dateID
    static func formatDateID(from date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM-dd-yyyy"
        return formatter.string(from: date)
    }
    
    // Convert yyyy-MM-dd string to mm-dd-yyyy dateID
    static func convertToDateID(from dateString: String) -> String? {
        let inputFormatter = DateFormatter()
        inputFormatter.dateFormat = "yyyy-MM-dd"
        guard let date = inputFormatter.date(from: dateString) else { return nil }
        return formatDateID(from: date)
    }
    
    // Check if a date response exists for a task
    func checkDateResponse(taskId: String, dateID: String, completion: @escaping (Bool, String?) -> Void) {
        guard let userId = userId else {
            completion(false, nil)
            return
        }
        firestore.collection("Users")
            .document(userId)
            .collection("myTasks")
            .document(taskId)
            .collection("Dates")
            .document(dateID)
            .getDocument { snapshot, error in
                if let error = error {
                    print("Date response check error: \(error)")
                    completion(false, nil)
                    return
                }
                if let data = snapshot?.data(), let response = data["response"] as? String {
                    completion(true, response)
                } else {
                    completion(false, nil)
                }
            }
    }
    
    // Get all dateIDs for a specific task
    func getDatesForTask(taskId: String, completion: @escaping ([String]) -> Void) {
        guard let userId = userId else {
            completion([])
            return
        }
        firestore.collection("Users")
            .document(userId)
            .collection("myTasks")
            .document(taskId)
            .collection("Dates")
            .getDocuments { snapshot, error in
                if let error = error {
                    print("Get dates error: \(error)")
                    completion([])
                    return
                }
                let dateIDs = snapshot?.documents.map { $0.documentID } ?? []
                // Sort newest first
                let sorted = dateIDs.sorted { dateID1, dateID2 in
                    let formatter = DateFormatter()
                    formatter.dateFormat = "MM-dd-yyyy"
                    guard let d1 = formatter.date(from: dateID1),
                          let d2 = formatter.date(from: dateID2) else { return false }
                    return d1 > d2
                }
                completion(sorted)
            }
    }
    
    // Save or update a date response for a task
    func saveDateResponse(taskId: String, dateID: String, response: String, completion: @escaping (Error?) -> Void) {
        guard let userId = userId else {
            completion(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No user ID"]))
            return
        }
        
        let todayDateID = TaskStore.formatDateID(from: Date())
        let isToday = dateID == todayDateID
        
        // Check if this task was already completed today
        checkDateResponse(taskId: taskId, dateID: todayDateID) { [weak self] alreadyCompleted, _ in
            guard let self = self else {
                completion(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "TaskStore deallocated"]))
                return
            }
            
            self.firestore.collection("Users")
                .document(userId)
                .collection("myTasks")
                .document(taskId)
                .collection("Dates")
                .document(dateID)
                .setData(["response": response], merge: true) { [weak self] error in
                    guard let self = self else {
                        completion(error)
                        return
                    }
                    
                    if error == nil {
                        // Invalidate streak cache when response is saved
                        self.invalidateStreakCache()
                        
                        // Award 2 XP if this is a new completion for today
                        if isToday && !alreadyCompleted {
                            self.awardXP(amount: 2) { xpError in
                                if let xpError = xpError {
                                    print("Error awarding XP: \(xpError.localizedDescription)")
                                }
                                
                                // Check if all tasks are completed after awarding XP
                                self.checkAllTasksCompletedIncludingTask(taskId: taskId) { allCompleted in
                                    if allCompleted {
                                        // Award 15 bonus XP for completing all tasks
                                        self.awardXP(amount: 15) { bonusError in
                                            if let bonusError = bonusError {
                                                print("Error awarding bonus XP: \(bonusError.localizedDescription)")
                                            } else {
                                                DispatchQueue.main.async {
                                                    NotificationCenter.default.post(name: .allTasksCompleted, object: nil)
                                                }
                                            }
                                        }
                                        
                                        // Increment total streak if all tasks completed
                                        self.incrementTotalStreakIfNeeded()
                                    }
                                }
                            }
                            
                            // Check for badge unlocks after task completion
                            self.checkAndUnlockBadges()
                        }
                    }
                    completion(error)
                }
        }
    }
    
    // Streak Computation
    
    // Get streak for a specific task (cached)
    func getTaskStreak(taskId: String, completion: @escaping (Int) -> Void) {
        if let cacheDate = streakCacheDate,
           Calendar.current.isDate(cacheDate, inSameDayAs: Date()),
           let cachedStreak = taskStreaks[taskId] {
            completion(cachedStreak)
            return
        }
        
        computeTaskStreak(taskId: taskId) { [weak self] streak in
            self?.taskStreaks[taskId] = streak
            self?.updateStreakCacheDate()
            completion(streak)
        }
    }
    
    // Get total tracker streak from user document
    func getTotalStreak(completion: @escaping (Int) -> Void) {
        guard let userId = userId else {
            completion(0)
            return
        }
        
        firestore.collection("Users").document(userId).getDocument { snapshot, error in
            if let error = error {
                completion(0)
                return
            }
            
            let data = snapshot?.data() ?? [:]
            let streak = data["totalStreak"] as? Int ?? 0
            completion(streak)
        }
    }
    
    // Compute streak for a specific task (consecutive days from today backwards)
    private func computeTaskStreak(taskId: String, completion: @escaping (Int) -> Void) {
        guard userId != nil else {
            completion(0)
            return
        }
        
        let calendar = Calendar.current
        let today = Date()
        let todayDateID = TaskStore.formatDateID(from: today)
        
        // Check if today is completed
        checkDateResponse(taskId: taskId, dateID: todayDateID) { [weak self] hasResponse, _ in
            guard let self = self else {
                completion(0)
                return
            }
            
            if hasResponse {
                // Include in streak and check backwards
                self.checkConsecutiveDays(taskId: taskId, startDate: today, currentStreak: 0) { finalStreak in
                    completion(finalStreak)
                }
            } else {
                // Don't break the streak, check from yesterday
                let yesterday = calendar.date(byAdding: .day, value: -1, to: today) ?? today
                self.checkConsecutiveDays(taskId: taskId, startDate: yesterday, currentStreak: 0) { finalStreak in
                    completion(finalStreak)
                }
            }
        }
    }
    
    // Recursively check consecutive days
    private func checkConsecutiveDays(taskId: String, startDate: Date, currentStreak: Int, completion: @escaping (Int) -> Void) {
        let calendar = Calendar.current
        let dateID = TaskStore.formatDateID(from: startDate)
        
        checkDateResponse(taskId: taskId, dateID: dateID) { [weak self] hasResponse, _ in
            guard let self = self else {
                completion(currentStreak)
                return
            }
            
            if hasResponse {
                let newStreak = currentStreak + 1
                let previousDate = calendar.date(byAdding: .day, value: -1, to: startDate) ?? startDate
                self.checkConsecutiveDays(taskId: taskId, startDate: previousDate, currentStreak: newStreak, completion: completion)
            } else {
                completion(currentStreak)
            }
        }
    }
    
    // Increment total streak if all tasks are completed and not yet incremented
    private func incrementTotalStreakIfNeeded() {
        guard let userId = userId else { return }
        
        let todayDateID = TaskStore.formatDateID(from: Date())
        let userRef = firestore.collection("Users").document(userId)
        
        // Check lastStreakDate to see if already incremented for today
        userRef.getDocument { [weak self] snapshot, error in
            guard self != nil else { return }
            
            if let error = error {
                return
            }
            
            let data = snapshot?.data() ?? [:]
            let lastStreakDate = data["lastStreakDate"] as? String
            
            // If incremented, don't increment again
            if lastStreakDate == todayDateID {
                return
            }
            
            // Get current totalStreak
            let currentStreak = data["totalStreak"] as? Int ?? 0
            
            // Check if yesterday was completed
            let calendar = Calendar.current
            let yesterday = calendar.date(byAdding: .day, value: -1, to: Date()) ?? Date()
            let yesterdayDateID = TaskStore.formatDateID(from: yesterday)
            
            let newStreak: Int
            if lastStreakDate == yesterdayDateID {
                // Consecutive day - increment
                newStreak = currentStreak + 1
            } else {
                // Not consecutive - reset to 1
                newStreak = 1
            }
            
            // Update totalStreak and lastStreakDate
            userRef.setData([
                "totalStreak": newStreak,
                "lastStreakDate": todayDateID
            ], merge: true) { error in
                if let error = error {
                    print("Error updating total streak: \(error.localizedDescription)")
                } else {
                    NotificationCenter.default.post(name: .streaksUpdated, object: nil)
                }
            }
        }
    }
    
    // Check if streak should be reset on app launch
    func checkStreakOnAppLaunch() {
        guard let userId = userId else { return }
        
        let todayDateID = TaskStore.formatDateID(from: Date())
        let calendar = Calendar.current
        let yesterday = calendar.date(byAdding: .day, value: -1, to: Date()) ?? Date()
        let yesterdayDateID = TaskStore.formatDateID(from: yesterday)
        
        let userRef = firestore.collection("Users").document(userId)
        
        userRef.getDocument { [weak self] snapshot, error in
            guard let self = self else { return }
            
            if let error = error {
                return
            }
            
            let data = snapshot?.data() ?? [:]
            let lastStreakDate = data["lastStreakDate"] as? String
            
            if let lastDate = lastStreakDate, lastDate != todayDateID && lastDate != yesterdayDateID {
                // Last streak was more than 1 day ago - reset streak
                userRef.setData([
                    "totalStreak": 0,
                    "lastStreakDate": nil
                ], merge: true) { error in
                    if let error = error {
                        print("Error resetting streak: \(error.localizedDescription)")
                    } else {
                        NotificationCenter.default.post(name: .streaksUpdated, object: nil)
                    }
                }
                return
            }
            
            // Check if all tasks are completed today
            self.checkAllTasksCompleted { allCompleted in
                if allCompleted {
                    self.incrementTotalStreakIfNeeded()
                }
            }
        }
    }
    
    // Invalidate streak cache (call when responses change)
    private func invalidateStreakCache() {
        taskStreaks.removeAll()
        totalStreak = 0
        streakCacheDate = nil
        NotificationCenter.default.post(name: .streaksUpdated, object: nil)
    }
    
    // Update streak cache date to today
    private func updateStreakCacheDate() {
        streakCacheDate = Date()
    }
    
    // Affirmations API
    func fetchAffirmation(completion: @escaping (Result<String, Error>) -> Void) {
        guard let url = URL(string: "https://www.affirmations.dev/") else {
            completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])))
            return
        }
        
        let task = URLSession.shared.dataTask(with: url) { data, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let data = data else {
                completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No data received"])))
                return
            }
            
            do {
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let affirmation = json["affirmation"] as? String {
                    completion(.success(affirmation))
                } else {
                    completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid response format"])))
                }
            } catch {
                completion(.failure(error))
            }
        }
        
        task.resume()
    }
    
    // Fact API
    func fetchFact(completion: @escaping (Result<String, Error>) -> Void) {
        guard let url = URL(string: "https://uselessfacts.jsph.pl/api/v2/facts/today") else {
            completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])))
            return
        }
        
        let task = URLSession.shared.dataTask(with: url) { data, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let data = data else {
                completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No data received"])))
                return
            }
            
            do {
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    // Try different possible field names
                    if let fact = json["text"] as? String {
                        completion(.success(fact))
                    } else if let fact = json["fact"] as? String {
                        completion(.success(fact))
                    } else if let data = json["data"] as? [String: Any],
                              let fact = data["fact"] as? String {
                        completion(.success(fact))
                    } else {
                        completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid response format"])))
                    }
                } else {
                    completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid JSON format"])))
                }
            } catch {
                completion(.failure(error))
            }
        }
        
        task.resume()
    }
    
    // Check gratitude entry unique
    func checkIfGratitudeEntryExists(taskId: String, entryText: String, completion: @escaping (Bool) -> Void) {
        guard let userId = userId else {
            completion(false)
            return
        }
        
        // Normalize entry
        let normalizedEntry = entryText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        
        firestore.collection("Users")
            .document(userId)
            .collection("myTasks")
            .document(taskId)
            .collection("Dates")
            .getDocuments { snapshot, error in
                if let error = error {
                    print("Error checking for duplicate entry: \(error)")
                    completion(false)
                    return
                }
                
                guard let documents = snapshot?.documents else {
                    completion(false)
                    return
                }
                
                // Check if any existing entry has the same text
                for document in documents {
                    let data = document.data()
                    if let response = data["response"] as? String {
                        let normalizedResponse = response.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                        if normalizedResponse == normalizedEntry {
                            completion(true)
                            return
                        }
                    }
                }
                
                completion(false)
            }
    }
    
    // Article API
    func fetchRandomArticle(completion: @escaping (Result<ArticleData, Error>) -> Void) {
        let apiKey = ConfigManager.shared.getNewsAPIKeyOrFail()
        guard let url = URL(string: "https://newsapi.org/v2/top-headlines?country=us&apiKey=\(apiKey)") else {
            completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])))
            return
        }
        
        let task = URLSession.shared.dataTask(with: url) { data, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let data = data else {
                completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No data received"])))
                return
            }
            
            do {
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let articles = json["articles"] as? [[String: Any]],
                   !articles.isEmpty {
                    
                    // Randomly select one article
                    let randomIndex = Int.random(in: 0..<articles.count)
                    let selectedArticle = articles[randomIndex]
                    
                    // Extract article data
                    let title = selectedArticle["title"] as? String ?? "No title"
                    let description = selectedArticle["description"] as? String ?? "No description available"
                    let url = selectedArticle["url"] as? String ?? ""
                    
                    guard !url.isEmpty else {
                        completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "Article missing URL"])))
                        return
                    }
                    
                    let articleData = ArticleData(title: title, description: description, url: url)
                    completion(.success(articleData))
                } else {
                    completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No articles found in response"])))
                }
            } catch {
                completion(.failure(error))
            }
        }
        
        task.resume()
    }
    
    // Wordnik API - Fetch Word of the Day
    func fetchWordOfTheDay(completion: @escaping (Result<WordOfTheDay, Error>) -> Void) {
        let apiKey = ConfigManager.shared.getWordnikAPIKeyOrFail()
        guard let url = URL(string: "http://api.wordnik.com:80/v4/words.json/wordOfTheDay?api_key=\(apiKey)") else {
            completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])))
            return
        }
        
        let task = URLSession.shared.dataTask(with: url) { data, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let data = data else {
                completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No data received"])))
                return
            }
            
            do {
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    // Extract word
                    guard let word = json["word"] as? String else {
                        completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "Word not found in response"])))
                        return
                    }
                    
                    // Extract definitions
                    var definitions: [WordDefinition] = []
                    if let definitionsArray = json["definitions"] as? [[String: Any]] {
                        for defDict in definitionsArray {
                            if let partOfSpeech = defDict["partOfSpeech"] as? String,
                               let text = defDict["text"] as? String {
                                definitions.append(WordDefinition(partOfSpeech: partOfSpeech, text: text))
                            }
                        }
                    }
                    
                    // If no definitions found, try alternative structure
                    if definitions.isEmpty {
                        if let note = json["note"] as? String {
                            definitions.append(WordDefinition(partOfSpeech: "noun", text: note))
                        }
                    }
                    
                    guard !definitions.isEmpty else {
                        completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No definitions found"])))
                        return
                    }
                    
                    let wordOfTheDay = WordOfTheDay(word: word, definitions: definitions)
                    completion(.success(wordOfTheDay))
                } else {
                    completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid JSON response"])))
                }
            } catch {
                completion(.failure(error))
            }
        }
        
        task.resume()
    }
    
    // YouTube API
    
    // Meditation
    func fetchMeditationVideo(completion: @escaping (Result<YouTubeVideo, Error>) -> Void) {
        let apiKey = ConfigManager.shared.getYouTubeAPIKeyOrFail()
        
        // Search for meditation videos with medium duration
        guard let searchURL = URL(string: "https://www.googleapis.com/youtube/v3/search?part=snippet&q=meditation&videoEmbeddable=true&type=video&videoDuration=medium&maxResults=50&key=\(apiKey)") else {
            completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid search URL"])))
            return
        }
        
        let searchTask = URLSession.shared.dataTask(with: searchURL) { [weak self] data, response, error in
            guard let self = self else { return }
            
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let data = data else {
                completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No data received"])))
                return
            }
            
            do {
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let items = json["items"] as? [[String: Any]],
                   !items.isEmpty {
                    
                    let videoIds = items.compactMap { item -> String? in
                        if let id = item["id"] as? [String: Any],
                           let videoId = id["videoId"] as? String {
                            return videoId
                        }
                        return nil
                    }
                    
                    guard !videoIds.isEmpty else {
                        completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No video IDs found"])))
                        return
                    }
                    
                    // Fetch video details to get duration and filter for 5-10 minutes
                    let videoIdsString = videoIds.prefix(50).joined(separator: ",")
                    guard let detailsURL = URL(string: "https://www.googleapis.com/youtube/v3/videos?part=contentDetails,snippet&id=\(videoIdsString)&key=\(apiKey)") else {
                        completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid details URL"])))
                        return
                    }
                    
                    let detailsTask = URLSession.shared.dataTask(with: detailsURL) { data, response, error in
                        if let error = error {
                            completion(.failure(error))
                            return
                        }
                        
                        guard let data = data else {
                            completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No data received"])))
                            return
                        }
                        
                        do {
                            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                               let items = json["items"] as? [[String: Any]] {
                                
                                var validVideos: [YouTubeVideo] = []
                                
                                for item in items {
                                    if let snippet = item["snippet"] as? [String: Any],
                                       let contentDetails = item["contentDetails"] as? [String: Any],
                                       let videoId = item["id"] as? String,
                                       let durationString = contentDetails["duration"] as? String {
                                        
                                        let duration = self.parseISO8601Duration(durationString)
                                        
                                        // Check if duration is between 5-10 minutes (300-600 seconds)
                                        if duration >= 300 && duration <= 600 {
                                            let title = snippet["title"] as? String ?? "Meditation Video"
                                            let description = snippet["description"] as? String ?? ""
                                            let video = YouTubeVideo(videoId: videoId, title: title, description: description, duration: duration)
                                            validVideos.append(video)
                                        }
                                    }
                                }
                                
                                guard !validVideos.isEmpty else {
                                    completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No videos found in 5-10 minute range"])))
                                    return
                                }
                                
                                // Randomly select one video
                                let randomIndex = Int.random(in: 0..<validVideos.count)
                                completion(.success(validVideos[randomIndex]))
                            } else {
                                completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid response format"])))
                            }
                        } catch {
                            completion(.failure(error))
                        }
                    }
                    
                    detailsTask.resume()
                } else {
                    completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No videos found"])))
                }
            } catch {
                completion(.failure(error))
            }
        }
        
        searchTask.resume()
    }
    
    private func parseISO8601Duration(_ duration: String) -> Int {
        var durationString = duration.replacingOccurrences(of: "PT", with: "")
        var totalSeconds = 0
        
        if let hoursRange = durationString.range(of: "H") {
            let hoursString = String(durationString[..<hoursRange.lowerBound])
            if let hours = Int(hoursString) {
                totalSeconds += hours * 3600
            }
            durationString = String(durationString[hoursRange.upperBound...])
        }
        
        if let minutesRange = durationString.range(of: "M") {
            let minutesString = String(durationString[..<minutesRange.lowerBound])
            if let minutes = Int(minutesString) {
                totalSeconds += minutes * 60
            }
            durationString = String(durationString[minutesRange.upperBound...])
        }
        
        if let secondsRange = durationString.range(of: "S") {
            let secondsString = String(durationString[..<secondsRange.lowerBound])
            if let seconds = Int(secondsString) {
                totalSeconds += seconds
            }
        }
        
        return totalSeconds
    }
    
    // Yoga video
    func fetchYogaVideo(completion: @escaping (Result<YouTubeVideo, Error>) -> Void) {
        let apiKey = ConfigManager.shared.getYouTubeAPIKeyOrFail()
        
        // Search yoga videos medium duration
        guard let searchURL = URL(string: "https://www.googleapis.com/youtube/v3/search?part=snippet&q=yoga+flow&videoEmbeddable=true&type=video&videoDuration=medium&maxResults=50&key=\(apiKey)") else {
            completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid search URL"])))
            return
        }
        
        let searchTask = URLSession.shared.dataTask(with: searchURL) { [weak self] data, response, error in
            guard let self = self else { return }
            
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let data = data else {
                completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No data received"])))
                return
            }
            
            do {
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let items = json["items"] as? [[String: Any]],
                   !items.isEmpty {
                    
                    let videoIds = items.compactMap { item -> String? in
                        if let id = item["id"] as? [String: Any],
                           let videoId = id["videoId"] as? String {
                            return videoId
                        }
                        return nil
                    }
                    
                    guard !videoIds.isEmpty else {
                        completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No video IDs found"])))
                        return
                    }
                    
                    // Filter ~10 minutes
                    let videoIdsString = videoIds.prefix(50).joined(separator: ",")
                    guard let detailsURL = URL(string: "https://www.googleapis.com/youtube/v3/videos?part=contentDetails,snippet&id=\(videoIdsString)&key=\(apiKey)") else {
                        completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid details URL"])))
                        return
                    }
                    
                    let detailsTask = URLSession.shared.dataTask(with: detailsURL) { data, response, error in
                        if let error = error {
                            completion(.failure(error))
                            return
                        }
                        
                        guard let data = data else {
                            completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No data received"])))
                            return
                        }
                        
                        do {
                            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                               let items = json["items"] as? [[String: Any]] {
                                
                                var validVideos: [YouTubeVideo] = []
                                
                                for item in items {
                                    if let snippet = item["snippet"] as? [String: Any],
                                       let contentDetails = item["contentDetails"] as? [String: Any],
                                       let videoId = item["id"] as? String,
                                       let durationString = contentDetails["duration"] as? String {
                                        
                                        let duration = self.parseISO8601Duration(durationString)
                                        
                                        // Check if duration is between 8-12 minutes (480-720 seconds)
                                        if duration >= 480 && duration <= 720 {
                                            let title = snippet["title"] as? String ?? "Yoga Flow Video"
                                            let description = snippet["description"] as? String ?? ""
                                            let video = YouTubeVideo(videoId: videoId, title: title, description: description, duration: duration)
                                            validVideos.append(video)
                                        }
                                    }
                                }
                                
                                guard !validVideos.isEmpty else {
                                    completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No videos found in 8-12 minute range"])))
                                    return
                                }
                                
                                // Randomly select one video
                                let randomIndex = Int.random(in: 0..<validVideos.count)
                                completion(.success(validVideos[randomIndex]))
                            } else {
                                completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid response format"])))
                            }
                        } catch {
                            completion(.failure(error))
                        }
                    }
                    
                    detailsTask.resume()
                } else {
                    completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No videos found"])))
                }
            } catch {
                completion(.failure(error))
            }
        }
        
        searchTask.resume()
    }
    
    // Song video
    func fetchSongVideo(completion: @escaping (Result<YouTubeVideo, Error>) -> Void) {
        let apiKey = ConfigManager.shared.getYouTubeAPIKeyOrFail()
        
        // Search for popular songs (variety of search terms to get diverse results)
        let searchTerms = ["popular music", "top songs", "new music", "hits", "music video"]
        let randomTerm = searchTerms.randomElement() ?? "popular music"
        
        guard let searchURL = URL(string: "https://www.googleapis.com/youtube/v3/search?part=snippet&q=\(randomTerm)&videoEmbeddable=true&type=video&maxResults=50&key=\(apiKey)".addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "") else {
            completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid search URL"])))
            return
        }
        
        let searchTask = URLSession.shared.dataTask(with: searchURL) { [weak self] data, response, error in
            guard self != nil else { return }
            
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let data = data else {
                completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No data received"])))
                return
            }
            
            do {
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let items = json["items"] as? [[String: Any]],
                   !items.isEmpty {
                    
                    let videoIds = items.compactMap { item -> String? in
                        if let id = item["id"] as? [String: Any],
                           let videoId = id["videoId"] as? String {
                            return videoId
                        }
                        return nil
                    }
                    
                    guard !videoIds.isEmpty else {
                        completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No video IDs found"])))
                        return
                    }
                    
                    // Video details
                    let videoIdsString = videoIds.prefix(50).joined(separator: ",")
                    guard let detailsURL = URL(string: "https://www.googleapis.com/youtube/v3/videos?part=snippet&id=\(videoIdsString)&key=\(apiKey)") else {
                        completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid details URL"])))
                        return
                    }
                    
                    let detailsTask = URLSession.shared.dataTask(with: detailsURL) { data, response, error in
                        if let error = error {
                            completion(.failure(error))
                            return
                        }
                        
                        guard let data = data else {
                            completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No data received"])))
                            return
                        }
                        
                        do {
                            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                               let items = json["items"] as? [[String: Any]],
                               !items.isEmpty {
                                
                                var videos: [YouTubeVideo] = []
                                
                                for item in items {
                                    if let snippet = item["snippet"] as? [String: Any],
                                       let videoId = item["id"] as? String {
                                        let title = snippet["title"] as? String ?? "Music Video"
                                        let description = snippet["description"] as? String ?? ""
                                        let video = YouTubeVideo(videoId: videoId, title: title, description: description, duration: 0)
                                        videos.append(video)
                                    }
                                }
                                
                                guard !videos.isEmpty else {
                                    completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No videos found"])))
                                    return
                                }
                                
                                // Randomly select one video
                                let randomIndex = Int.random(in: 0..<videos.count)
                                completion(.success(videos[randomIndex]))
                            } else {
                                completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid response format"])))
                            }
                        } catch {
                            completion(.failure(error))
                        }
                    }
                    
                    detailsTask.resume()
                } else {
                    completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No videos found"])))
                }
            } catch {
                completion(.failure(error))
            }
        }
        
        searchTask.resume()
    }
    
    // Exercise video
    func fetchExerciseVideo(completion: @escaping (Result<YouTubeVideo, Error>) -> Void) {
        let apiKey = ConfigManager.shared.getYouTubeAPIKeyOrFail()
        
        // Search workout videos (various terms)
        let searchTerms = ["workout", "exercise", "fitness", "training", "cardio workout"]
        let randomTerm = searchTerms.randomElement() ?? "workout"
        
        guard let searchURL = URL(string: "https://www.googleapis.com/youtube/v3/search?part=snippet&q=\(randomTerm)&videoEmbeddable=true&type=video&videoDuration=long&maxResults=50&key=\(apiKey)".addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "") else {
            completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid search URL"])))
            return
        }
        
        let searchTask = URLSession.shared.dataTask(with: searchURL) { [weak self] data, response, error in
            guard let self = self else { return }
            
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let data = data else {
                completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No data received"])))
                return
            }
            
            do {
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let items = json["items"] as? [[String: Any]],
                   !items.isEmpty {
                    
                    let videoIds = items.compactMap { item -> String? in
                        if let id = item["id"] as? [String: Any],
                           let videoId = id["videoId"] as? String {
                            return videoId
                        }
                        return nil
                    }
                    
                    guard !videoIds.isEmpty else {
                        completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No video IDs found"])))
                        return
                    }
                    
                    // Filter for 20-45 minutes (1200-2700 seconds)
                    let videoIdsString = videoIds.prefix(50).joined(separator: ",")
                    guard let detailsURL = URL(string: "https://www.googleapis.com/youtube/v3/videos?part=contentDetails,snippet&id=\(videoIdsString)&key=\(apiKey)") else {
                        completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid details URL"])))
                        return
                    }
                    
                    let detailsTask = URLSession.shared.dataTask(with: detailsURL) { data, response, error in
                        if let error = error {
                            completion(.failure(error))
                            return
                        }
                        
                        guard let data = data else {
                            completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No data received"])))
                            return
                        }
                        
                        do {
                            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                               let items = json["items"] as? [[String: Any]] {
                                
                                var validVideos: [YouTubeVideo] = []
                                
                                for item in items {
                                    if let snippet = item["snippet"] as? [String: Any],
                                       let contentDetails = item["contentDetails"] as? [String: Any],
                                       let videoId = item["id"] as? String,
                                       let durationString = contentDetails["duration"] as? String {
                                        
                                        let duration = self.parseISO8601Duration(durationString)
                                        
                                        // Check if duration is between 20-45 minutes (1200-2700 seconds)
                                        if duration >= 1200 && duration <= 2700 {
                                            let title = snippet["title"] as? String ?? "Workout Video"
                                            let description = snippet["description"] as? String ?? ""
                                            let video = YouTubeVideo(videoId: videoId, title: title, description: description, duration: duration)
                                            validVideos.append(video)
                                        }
                                    }
                                }
                                
                                guard !validVideos.isEmpty else {
                                    completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No videos found in 20-45 minute range"])))
                                    return
                                }
                                
                                // Randomly select one video
                                let randomIndex = Int.random(in: 0..<validVideos.count)
                                completion(.success(validVideos[randomIndex]))
                            } else {
                                completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid response format"])))
                            }
                        } catch {
                            completion(.failure(error))
                        }
                    }
                    
                    detailsTask.resume()
                } else {
                    completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No videos found"])))
                }
            } catch {
                completion(.failure(error))
            }
        }
        
        searchTask.resume()
    }
    
    // Badge Methods
    
    // Check and unlock badges after task completion
    func checkAndUnlockBadges() {
        guard let userId = userId else { return }
        
        // Fetch all badges from global Badges collection
        firestore.collection("Badges").getDocuments { [weak self] snapshot, error in
            guard let self = self else { return }
            
            if let error = error {
                print("Error fetching badges: \(error.localizedDescription)")
                return
            }
            
            guard let documents = snapshot?.documents else { return }
            
            // Get user's currently unlocked badges
            self.fetchUnlockedBadges { unlockedBadges in
                let unlockedBadgeNames = Set(unlockedBadges.map { $0.badge })
                
                for doc in documents {
                    let data = doc.data()
                    guard let badgeName = data["badge"] as? String,
                          let desc = data["desc"] as? String,
                          let image = data["image"] as? String else {
                        continue
                    }
                    
                    if unlockedBadgeNames.contains(badgeName) {
                        continue
                    }
                    
                    self.checkBadgeCriteria(badgeName: badgeName) { [weak self] meetsCriteria in
                        guard let self = self, meetsCriteria else { return }
                        
                        // Add badge to user's myBadges collection if meets criteria
                        let badgeData: [String: Any] = [
                            "badge": badgeName,
                            "desc": desc,
                            "image": image
                        ]
                        
                        self.firestore.collection("Users")
                            .document(userId)
                            .collection("myBadges")
                            .document(doc.documentID)
                            .setData(badgeData) { error in
                                if let error = error {
                                    print("Error unlocking badge \(badgeName): \(error.localizedDescription)")
                                } else {
                                    NotificationCenter.default.post(
                                        name: .badgeUnlocked,
                                        object: nil,
                                        userInfo: [
                                            "badgeName": badgeName,
                                            "badgeDesc": desc,
                                            "badgeImage": image
                                        ]
                                    )
                                }
                            }
                    }
                }
            }
        }
    }
    
    // Check if user meets criteria for a specific badge
    private func checkBadgeCriteria(badgeName: String, completion: @escaping (Bool) -> Void) {
        switch badgeName {
        case "Starter Streak":
            getTotalStreak { streak in
                completion(streak >= 3)
            }
            
        case "One-week Warrior":
            getTotalStreak { streak in
                completion(streak >= 7)
            }
            
        case "Lunar Legend":
            getTotalStreak { streak in
                completion(streak >= 30)
            }
            
        case "100 Day Club":
            getTotalStreak { streak in
                completion(streak >= 100)
            }
            
        case "Year One":
            getTotalStreak { streak in
                completion(streak >= 365)
            }
            
        case "Life Long Learner":
            getTotalStreak { streak in
                completion(streak >= 500)
            }
            
        case "Omni-Doer":
            checkOmniDoerBadge(completion: completion)
            
        case "All Systems Go":
            checkAllSystemsGoBadge(completion: completion)
            
        case "Minimalist":
            checkMinimalistBadge(completion: completion)
            
        case "Collector":
            checkCollectorBadge(completion: completion)
            
        default:
            completion(false)
        }
    }
    
    // Check Omni-Doer badge: 50+ days of each task
    private func checkOmniDoerBadge(completion: @escaping (Bool) -> Void) {
        guard userId != nil else {
            completion(false)
            return
        }
        
        let activeTasks = self.activeTasks()
        guard !activeTasks.isEmpty else {
            completion(false)
            return
        }
        
        let group = DispatchGroup()
        var allTasksHave50Plus = true
        
        for task in activeTasks {
            group.enter()
            self.getDatesForTask(taskId: task.id) { dateIDs in
                if dateIDs.count < 50 {
                    allTasksHave50Plus = false
                }
                group.leave()
            }
        }
        
        group.notify(queue: .main) {
            completion(allTasksHave50Plus)
        }
    }
    
    // Check All Systems Go badge: 3+ day streak with all possible tasks active
    private func checkAllSystemsGoBadge(completion: @escaping (Bool) -> Void) {
        guard let userId = userId else {
            completion(false)
            return
        }
        
        // Check total streak >= 3
        getTotalStreak { [weak self] streak in
            guard let self = self, streak >= 3 else {
                completion(false)
                return
            }
            
            // Get all tasks from global Tasks collection
            self.firestore.collection("Tasks").getDocuments { snapshot, error in
                if let error = error {
                    print("Error fetching global tasks: \(error.localizedDescription)")
                    completion(false)
                    return
                }
                
                guard let documents = snapshot?.documents, !documents.isEmpty else {
                    completion(false)
                    return
                }
                
                let allGlobalTaskIds = Set(documents.map { $0.documentID })
                
                let userTasksRef = self.firestore.collection("Users")
                    .document(userId)
                    .collection("myTasks")
                
                userTasksRef.getDocuments { userSnapshot, userError in
                    if let userError = userError {
                        print("Error fetching user tasks: \(userError.localizedDescription)")
                        completion(false)
                        return
                    }
                    
                    guard let userDocuments = userSnapshot?.documents else {
                        completion(false)
                        return
                    }
                    
                    // Check if user has all global tasks and they're all active
                    var allActive = true
                    for globalTaskId in allGlobalTaskIds {
                        if let userTaskDoc = userDocuments.first(where: { $0.documentID == globalTaskId }) {
                            let data = userTaskDoc.data()
                            let isActive = data["isActive"] as? Bool ?? false
                            if !isActive {
                                allActive = false
                                break
                            }
                        } else {
                            allActive = false
                            break
                        }
                    }
                    
                    completion(allActive)
                }
            }
        }
    }
    
    // Check Minimalist badge: 3+ day streak with 3 or fewer tasks
    private func checkMinimalistBadge(completion: @escaping (Bool) -> Void) {
        getTotalStreak { [weak self] streak in
            guard let self = self else {
                completion(false)
                return
            }
            
            guard streak >= 3 else {
                completion(false)
                return
            }
            
            let activeTasks = self.activeTasks()
            completion(activeTasks.count <= 3)
        }
    }
    
    // Check Collector badge: Purchased all items
    private func checkCollectorBadge(completion: @escaping (Bool) -> Void) {
        guard let userId = userId else {
            completion(false)
            return
        }
        
        // Get all items from global Items collection
        firestore.collection("Items").getDocuments { [weak self] itemsSnapshot, itemsError in
            guard let self = self else {
                completion(false)
                return
            }
            
            if let itemsError = itemsError {
                print("Error fetching items: \(itemsError.localizedDescription)")
                completion(false)
                return
            }
            
            guard let itemsDocuments = itemsSnapshot?.documents else {
                completion(false)
                return
            }
            
            let allItemIds = Set(itemsDocuments.map { $0.documentID })
            
            // Get user's purchased items
            self.firestore.collection("Users")
                .document(userId)
                .collection("myItems")
                .getDocuments { userItemsSnapshot, userItemsError in
                    if let userItemsError = userItemsError {
                        print("Error fetching user items: \(userItemsError.localizedDescription)")
                        completion(false)
                        return
                    }
                    
                    guard let userItemsDocuments = userItemsSnapshot?.documents else {
                        completion(false)
                        return
                    }
                    
                    let purchasedItemIds = Set(userItemsDocuments.map { $0.documentID })
                    
                    // Check if user has purchased all items
                    let hasAllItems = allItemIds.isSubset(of: purchasedItemIds)
                    completion(hasAllItems)
                }
        }
    }
    
    // Fetch all badges currently unlocked for the user
    func fetchUnlockedBadges(completion: @escaping ([BadgeItem]) -> Void) {
        guard let userId = userId else {
            completion([])
            return
        }
        
        firestore.collection("Users").document(userId).collection("myBadges")
            .getDocuments { snapshot, error in
                if let error = error {
                    print("Error fetching badges: \(error.localizedDescription)")
                    completion([])
                    return
                }
                
                guard let documents = snapshot?.documents else {
                    completion([])
                    return
                }
                
                let badges = documents.compactMap { doc -> BadgeItem? in
                    let data = doc.data()
                    guard let badge = data["badge"] as? String,
                          let desc = data["desc"] as? String,
                          let image = data["image"] as? String else {
                        return nil
                    }
                    return BadgeItem(
                        id: doc.documentID,
                        badge: badge,
                        desc: desc,
                        image: image
                    )
                }
                
                completion(badges)
            }
    }
    
    // Shop / Items
    
    // Fetch global shop items from Items collection and user's owned items from myItems
    func fetchShopData(completion: @escaping ([ShopItem], [UserItem]) -> Void) {
        guard let userId = userId else {
            completion([], [])
            return
        }
        
        let userItemsRef = firestore.collection("Users").document(userId).collection("myItems")
        let globalItemsRef = firestore.collection("Items")
        
        // Fetch user items
        userItemsRef.getDocuments { [weak self] userSnapshot, userError in
            guard self != nil else {
                completion([], [])
                return
            }
            
            if let userError = userError {
                print("Error fetching user items: \(userError.localizedDescription)")
            }
            
            let ownedItems: [UserItem] = userSnapshot?.documents.compactMap { doc in
                let data = doc.data()
                guard let item = data["item"] as? String,
                      let cost = data["cost"] as? Int,
                      let themeKey = data["themeKey"] as? String,
                      let isActive = data["isActive"] as? Bool else {
                    return nil
                }
                return UserItem(
                    id: doc.documentID,
                    item: item,
                    cost: cost,
                    themeKey: themeKey,
                    isActive: isActive
                )
            } ?? []
            
            let ownedIds = Set(ownedItems.map { $0.id })
            
            // Fetch global items
            globalItemsRef.getDocuments { snapshot, error in
                if let error = error {
                    print("Error fetching shop items: \(error.localizedDescription)")
                    completion([], ownedItems)
                    return
                }
                
                guard let documents = snapshot?.documents else {
                    completion([], ownedItems)
                    return
                }
                
                // Filter out items already owned
                let shopItems: [ShopItem] = documents.compactMap { doc in
                    if ownedIds.contains(doc.documentID) {
                        return nil
                    }
                    let data = doc.data()
                    guard let item = data["item"] as? String,
                          let cost = data["cost"] as? Int,
                          let themeKey = data["themeKey"] as? String else {
                        return nil
                    }
                    return ShopItem(
                        id: doc.documentID,
                        item: item,
                        cost: cost,
                        themeKey: themeKey
                    )
                }
                
                completion(shopItems, ownedItems)
            }
        }
    }
    
    // Purchase a shop item: deduct XP and add to myItems
    func purchaseItem(_ item: ShopItem, completion: @escaping (Result<Void, Error>) -> Void) {
        guard let userId = userId else {
            completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No user ID"])))
            return
        }
        
        let userRef = firestore.collection("Users").document(userId)
        let userItemRef = userRef.collection("myItems").document(item.id)
        
        // Check if already owned
        userItemRef.getDocument { [weak self] snapshot, error in
            guard let self = self else {
                completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "TaskStore deallocated"])))
                return
            }
            
            if let error = error {
                completion(.failure(error))
                return
            }
            
            if snapshot?.exists == true {
                completion(.success(()))
                return
            }
            
            // Get current XP
            userRef.getDocument { snapshot, error in
                if let error = error {
                    completion(.failure(error))
                    return
                }
                
                let data = snapshot?.data() ?? [:]
                let currentXP = data["xp"] as? Int ?? 0
                
                guard currentXP >= item.cost else {
                    let err = NSError(domain: "TaskStore", code: -2, userInfo: [NSLocalizedDescriptionKey: "Not enough XP to purchase this item."])
                    completion(.failure(err))
                    return
                }
                
                let newXP = currentXP - item.cost
                
                let batch = self.firestore.batch()
                batch.setData([
                    "item": item.item,
                    "cost": item.cost,
                    "themeKey": item.themeKey,
                    "isActive": false
                ], forDocument: userItemRef)
                
                batch.setData(["xp": newXP], forDocument: userRef, merge: true)
                
                batch.commit { error in
                    if let error = error {
                        completion(.failure(error))
                    } else {
                        completion(.success(()))
                    }
                }
            }
        }
    }
    
    // Activate a user-owned item, deactivate others, and update active theme
    func activateUserItem(_ item: UserItem, completion: @escaping (Result<Void, Error>) -> Void) {
        guard let userId = userId else {
            completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No user ID"])))
            return
        }
        
        let userRef = firestore.collection("Users").document(userId)
        let itemsRef = userRef.collection("myItems")
        
        // Fetch all user items to deactivate others
        itemsRef.getDocuments { [weak self] snapshot, error in
            guard let self = self else {
                completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "TaskStore deallocated"])))
                return
            }
            
            if let error = error {
                completion(.failure(error))
                return
            }
            
            let batch = self.firestore.batch()
            
            snapshot?.documents.forEach { doc in
                let isTarget = (doc.documentID == item.id)
                batch.setData(["isActive": isTarget], forDocument: doc.reference, merge: true)
            }
            
            // Update activeThemeKey on user document
            batch.setData(["activeThemeKey": item.themeKey], forDocument: userRef, merge: true)
            
            batch.commit { error in
                if let error = error {
                    completion(.failure(error))
                } else {
                    ThemeManager.shared.setTheme(key: item.themeKey)
                    completion(.success(()))
                }
            }
        }
    }
    
    // Activate the default theme: deactivate all user items, set activeThemeKey to \"default\"
    func activateDefaultTheme(completion: @escaping (Result<Void, Error>) -> Void) {
        guard let userId = userId else {
            completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No user ID"])))
            return
        }
        
        let userRef = firestore.collection("Users").document(userId)
        let itemsRef = userRef.collection("myItems")
        
        itemsRef.getDocuments { [weak self] snapshot, error in
            guard let self = self else {
                completion(.failure(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "TaskStore deallocated"])))
                return
            }
            
            if let error = error {
                completion(.failure(error))
                return
            }
            
            let batch = self.firestore.batch()
            
            snapshot?.documents.forEach { doc in
                batch.setData(["isActive": false], forDocument: doc.reference, merge: true)
            }
            
            batch.setData(["activeThemeKey": "default"], forDocument: userRef, merge: true)
            
            batch.commit { error in
                if let error = error {
                    completion(.failure(error))
                } else {
                    ThemeManager.shared.setTheme(key: "default")
                    completion(.success(()))
                }
            }
        }
    }
    
    // Load the user's active theme key (default: \"default\")
    func getActiveThemeKey(completion: @escaping (String) -> Void) {
        guard let userId = userId else {
            completion("default")
            return
        }
        
        firestore.collection("Users").document(userId).getDocument { snapshot, error in
            if let error = error {
                print("Error fetching activeThemeKey: \(error.localizedDescription)")
                completion("default")
                return
            }
            
            let data = snapshot?.data() ?? [:]
            let key = data["activeThemeKey"] as? String ?? "default"
            completion(key)
        }
    }
    
    // User/Account Data
    
    // Fetch username for current user
    func getUsername(completion: @escaping (String?) -> Void) {
        guard let userId = userId else {
            completion(nil)
            return
        }
        
        firestore.collection("Users").document(userId).getDocument { snapshot, error in
            if let error = error {
                print("Error fetching username: \(error.localizedDescription)")
                completion(nil)
                return
            }
            
            let data = snapshot?.data() ?? [:]
            let username = data["username"] as? String
            completion(username)
        }
    }
    
    // Check if user has valid profile data (username exists)
    func hasValidUserProfile(completion: @escaping (Bool) -> Void) {
        guard let userId = userId else {
            completion(false)
            return
        }
        
        firestore.collection("Users").document(userId).getDocument { snapshot, error in
            if let error = error {
                print("Error checking user profile: \(error.localizedDescription)")
                completion(false)
                return
            }
            
            guard let data = snapshot?.data(),
                  let username = data["username"] as? String,
                  !username.isEmpty else {
                completion(false)
                return
            }
            
            completion(true)
        }
    }
    
    // XP System
    
    // Get current XP for the user
    func getXP(completion: @escaping (Int) -> Void) {
        guard let userId = userId else {
            completion(0)
            return
        }
        
        firestore.collection("Users").document(userId).getDocument { snapshot, error in
            if let error = error {
                print("Error fetching XP: \(error.localizedDescription)")
                completion(0)
                return
            }
            
            if let data = snapshot?.data(), let xp = data["xp"] as? Int {
                completion(xp)
            } else {
                completion(0)
            }
        }
    }
    
    // Award XP to the user
    func awardXP(amount: Int, completion: @escaping (Error?) -> Void) {
        guard let userId = userId else {
            completion(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "No user ID"]))
            return
        }
        
        let userRef = firestore.collection("Users").document(userId)
        
        userRef.getDocument { [weak self] snapshot, error in
            guard self != nil else {
                completion(NSError(domain: "TaskStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "TaskStore deallocated"]))
                return
            }
            
            if let error = error {
                completion(error)
                return
            }
            
            let currentXP = (snapshot?.data()?["xp"] as? Int) ?? 0
            let newXP = currentXP + amount
            
            userRef.setData(["xp": newXP], merge: true) { error in
                completion(error)
            }
        }
    }
    
    // Check if all active tasks are completed for today
    func checkAllTasksCompleted(completion: @escaping (Bool) -> Void) {
        guard userId != nil else {
            completion(false)
            return
        }
        
        let todayDateID = TaskStore.formatDateID(from: Date())
        let activeTasks = self.activeTasks()
        
        guard !activeTasks.isEmpty else {
            completion(false)
            return
        }
        
        var completedCount = 0
        let totalTasks = activeTasks.count
        let group = DispatchGroup()
        
        for task in activeTasks {
            group.enter()
            self.checkDateResponse(taskId: task.id, dateID: todayDateID) { hasResponse, _ in
                if hasResponse {
                    completedCount += 1
                }
                group.leave()
            }
        }
        
        group.notify(queue: .main) {
            completion(completedCount == totalTasks)
        }
    }
    
    // Check if all active tasks are completed (including just completed task)
    private func checkAllTasksCompletedIncludingTask(taskId: String, completion: @escaping (Bool) -> Void) {
        guard userId != nil else {
            completion(false)
            return
        }
        
        let todayDateID = TaskStore.formatDateID(from: Date())
        let activeTasks = self.activeTasks()
        
        guard !activeTasks.isEmpty else {
            completion(false)
            return
        }
        
        var completedCount = 1
        let totalTasks = activeTasks.count
        let group = DispatchGroup()
        
        for task in activeTasks {
            if task.id == taskId {
                continue
            }
            
            group.enter()
            self.checkDateResponse(taskId: task.id, dateID: todayDateID) { hasResponse, _ in
                if hasResponse {
                    completedCount += 1
                }
                group.leave()
            }
        }
        
        group.notify(queue: .main) {
            completion(completedCount == totalTasks)
        }
    }
    
    // Check and potentially award random bonus XP
    /// Conditions: streak >= 3, completed > 1/3 of active tasks, random chance, and enough days since last bonus
    func checkRandomBonusXP(completion: @escaping (Bool, Int?) -> Void) {
        guard let userId = userId else {
            completion(false, nil)
            return
        }
        
        let userRef = firestore.collection("Users").document(userId)
        
        // Get user data to check last bonus date and streak
        userRef.getDocument { [weak self] snapshot, error in
            guard let self = self else {
                completion(false, nil)
                return
            }
            
            if let error = error {
                print("Error checking random bonus: \(error.localizedDescription)")
                completion(false, nil)
                return
            }
            
            let data = snapshot?.data() ?? [:]
            let lastBonusDate = (data["lastBonusDate"] as? Timestamp)?.dateValue()
            let today = Date()
            
            // Check if enough days have passed (2-4 days randomly)
            if let lastBonus = lastBonusDate {
                let daysSince = Calendar.current.dateComponents([.day], from: lastBonus, to: today).day ?? 0
                if daysSince < 2 {
                    completion(false, nil)
                    return
                }
            }
            
            // Check streak (must be >= 3)
            self.getTotalStreak { streak in
                guard streak >= 3 else {
                    completion(false, nil)
                    return
                }
                
                // Check if completed > 1/3 of active tasks
                let todayDateID = TaskStore.formatDateID(from: today)
                let activeTasks = self.activeTasks()
                let requiredCompletion = max(1, Int(ceil(Double(activeTasks.count) / 3.0)))
                
                var completedCount = 0
                let group = DispatchGroup()
                
                for task in activeTasks {
                    group.enter()
                    self.checkDateResponse(taskId: task.id, dateID: todayDateID) { hasResponse, _ in
                        if hasResponse {
                            completedCount += 1
                        }
                        group.leave()
                    }
                }
                
                group.notify(queue: .main) {
                    guard completedCount > requiredCompletion else {
                        completion(false, nil)
                        return
                    }
                    
                    // Random chance: 25% probability
                    let shouldAward = Int.random(in: 1...100) <= 25
                    
                    if shouldAward {
                        // Award 5 XP and update lastBonusDate
                        self.awardXP(amount: 5) { error in
                            if error == nil {
                                userRef.setData(["lastBonusDate": Timestamp(date: today)], merge: true) { _ in }
                                completion(true, 5)
                            } else {
                                completion(false, nil)
                            }
                        }
                    } else {
                        completion(false, nil)
                    }
                }
            }
        }
    }
}
