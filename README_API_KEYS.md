# API Keys Setup

This application requires API keys to function properly. Follow these steps to set up your API keys.

## Quick Setup

1. **Copy the example config file:**
   ```bash
   cp "habit tracker/Config.plist.example" "habit tracker/Config.plist"
   ```

2. **Get your API keys:**
   - **YouTube API Key**: Get one from [Google Cloud Console](https://console.cloud.google.com/apis/credentials)
   - **NewsAPI Key**: Get one from [NewsAPI.org](https://newsapi.org/register)
   - **Wordnik Key**: Get one from [wordnik.com](https://developer.wordnik.com/)

3. **Edit `Config.plist`** and replace the placeholder values with your actual API keys:
   ```xml
   <key>YouTubeAPIKey</key>
   <string>YOUR_YOUTUBE_API_KEY_HERE</string>
   <key>NewsAPIKey</key>
   <string>YOUR_NEWS_API_KEY_HERE</string>
    <key>WordnikAPIKey</key>
   <string>YOUR_WORDNIK_API_KEY_HERE</string>
   ```

4. **Add Config.plist to Xcode:**
   - In Xcode, right-click on the "habit tracker" folder
   - Select "Add Files to 'habit tracker'..."
   - Select `Config.plist`
   - Make sure "Copy items if needed" is **unchecked** (file should already be in the project)
   - Make sure "habit tracker" target is checked
   - Click "Add"

