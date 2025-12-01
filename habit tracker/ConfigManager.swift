import Foundation

class ConfigManager {
    static let shared = ConfigManager()
    
    private var config: [String: Any]?
    
    private init() {
        loadConfig()
    }
    
    private func loadConfig() {
        guard let path = Bundle.main.path(forResource: "Config", ofType: "plist"),
              let plist = NSDictionary(contentsOfFile: path) as? [String: Any] else {
            print("Warning: Config.plist not found. Please copy Config.plist.example to Config.plist and add your API keys.")
            return
        }
        config = plist
    }
    
    func getYouTubeAPIKey() -> String? {
        return config?["YouTubeAPIKey"] as? String
    }
    
    // Get YouTube API key with fallback error handling
    func getYouTubeAPIKeyOrFail() -> String {
        guard let key = getYouTubeAPIKey(), !key.isEmpty else {
            fatalError("YouTube API key not found in Config.plist. Please copy Config.plist.example to Config.plist and add your API key.")
        }
        return key
    }
    
    func getNewsAPIKey() -> String? {
        return config?["NewsAPIKey"] as? String
    }
    
    // Get NewsAPI key with fallback error handling
    func getNewsAPIKeyOrFail() -> String {
        guard let key = getNewsAPIKey(), !key.isEmpty else {
            fatalError("NewsAPI key not found in Config.plist. Please copy Config.plist.example to Config.plist and add your API key.")
        }
        return key
    }
    
    func getWordnikAPIKey() -> String? {
        return config?["WordnikAPIKey"] as? String
    }
    
    // Get WordnikAPI key with fallback error handling
    func getWordnikAPIKeyOrFail() -> String {
        guard let key = getWordnikAPIKey(), !key.isEmpty else {
            fatalError("Wordnik API key not found in Config.plist. Please copy Config.plist.example to Config.plist and add your API key.")
        }
        return key
    }
}

