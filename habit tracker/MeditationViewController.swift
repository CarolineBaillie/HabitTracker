import UIKit
import WebKit

class MeditationViewController: UIViewController {
    
    // Properties
    var taskId: String = ""
    var dateID: String? = nil
    
    private var isToday: Bool {
        guard let dateID = dateID else { return true }
        let todayDateID = TaskStore.formatDateID(from: Date())
        return dateID == todayDateID
    }
    
    private var currentVideo: YouTubeVideo?
    
    // UI Elements
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = "Daily Meditation"
        label.font = UIFont.systemFont(ofSize: 24, weight: .bold)
        label.textColor = .label
        label.textAlignment = .center
        return label
    }()
    
    private let videoTitleLabel: UILabel = {
        let label = UILabel()
        label.text = "Loading meditation video..."
        label.font = UIFont.systemFont(ofSize: 18, weight: .semibold)
        label.textColor = .label
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()
    
    private let webView: WKWebView = {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.preferences.javaScriptEnabled = true
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.backgroundColor = .black
        webView.layer.cornerRadius = 12
        webView.clipsToBounds = true
        return webView
    }()
    
    private let openInSafariButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Open Video in Safari", for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 18, weight: .semibold)
        button.backgroundColor = .clear
        button.setTitleColor(.label, for: .normal)
        button.layer.cornerRadius = 12
        button.layer.borderWidth = 1
        button.layer.borderColor = UIColor.label.cgColor
        button.contentEdgeInsets = UIEdgeInsets(top: 12, left: 24, bottom: 12, right: 24)
        button.isHidden = true
        return button
    }()
    
    private let activityIndicator: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .large)
        indicator.hidesWhenStopped = true
        return indicator
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupConstraints()
        setupActions()
        setupThemeSupport()
        loadVideo()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
    }
    
    deinit {
        removeThemeObserver()
    }
    
    private func setupActions() {
        openInSafariButton.addTarget(self, action: #selector(openInSafariButtonTapped), for: .touchUpInside)
    }
    
    // Setup Methods
    private func setupUI() {
        view.backgroundColor = .systemBackground
        title = "Meditation"
        
        // Navigation
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "arrow.left"),
            style: .plain,
            target: self,
            action: #selector(backButtonTapped)
        )
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "house"),
            style: .plain,
            target: self,
            action: #selector(homeButtonTapped)
        )
        
        view.addSubview(titleLabel)
        view.addSubview(videoTitleLabel)
        view.addSubview(webView)
        view.addSubview(openInSafariButton)
        view.addSubview(activityIndicator)
        
        // Set up web view delegate to detect errors
        webView.navigationDelegate = self
    }
    
    private func setupConstraints() {
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        videoTitleLabel.translatesAutoresizingMaskIntoConstraints = false
        webView.translatesAutoresizingMaskIntoConstraints = false
        openInSafariButton.translatesAutoresizingMaskIntoConstraints = false
        activityIndicator.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 40),
            titleLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            titleLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            
            videoTitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 20),
            videoTitleLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            videoTitleLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            
            webView.topAnchor.constraint(equalTo: videoTitleLabel.bottomAnchor, constant: 20),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            webView.heightAnchor.constraint(equalToConstant: 250),
            
            openInSafariButton.topAnchor.constraint(equalTo: webView.bottomAnchor, constant: 16),
            openInSafariButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            
            activityIndicator.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            activityIndicator.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
    }
    
    private func loadVideo() {
        // Show loading state
        DispatchQueue.main.async {
            self.activityIndicator.startAnimating()
            self.videoTitleLabel.text = "Loading meditation video..."
            self.videoTitleLabel.isHidden = false
            self.webView.isHidden = true
            self.openInSafariButton.isHidden = true
        }
        
        let targetDateID = dateID ?? TaskStore.formatDateID(from: Date())
        
        if taskId.isEmpty {
            let activeTasks = TaskStore.shared.activeTasks()
            let meditationTask = activeTasks.first { task in
                task.task.localizedCaseInsensitiveContains("meditate")
            }
            guard let meditationId = meditationTask?.id else {
                DispatchQueue.main.async {
                    self.activityIndicator.stopAnimating()
                    self.videoTitleLabel.text = "Meditation task not found."
                    self.videoTitleLabel.textColor = .secondaryLabel
                    self.videoTitleLabel.isHidden = false
                }
                return
            }
            taskId = meditationId
        }
        
        // Check if video saved already
        TaskStore.shared.checkDateResponse(taskId: taskId, dateID: targetDateID) { [weak self] hasResponse, response in
            guard let self = self else { return }
            
            DispatchQueue.main.async {
                self.activityIndicator.stopAnimating()
                
                if hasResponse, let savedVideoId = response, !savedVideoId.isEmpty {
                    // Load saved video (videoId is stored as the response)
                    let video = YouTubeVideo(videoId: savedVideoId, title: "Meditation Video", description: "", duration: 0)
                    self.displayVideo(video)
                } else if self.isToday {
                    // Fetch new video (today)
                    self.fetchAndDisplayVideo(dateID: targetDateID)
                } else {
                    // For past dates
                    self.videoTitleLabel.text = "No meditation video for this date."
                    self.videoTitleLabel.textColor = .secondaryLabel
                    self.videoTitleLabel.isHidden = false
                    self.webView.isHidden = true
                }
            }
        }
    }
    
    private func fetchAndDisplayVideo(dateID: String) {
        print("MeditationViewController: fetchAndDisplayVideo called")
        DispatchQueue.main.async {
            self.activityIndicator.startAnimating()
            self.videoTitleLabel.text = "Loading meditation video..."
            self.videoTitleLabel.isHidden = false
            self.webView.isHidden = true
        }
        
        TaskStore.shared.fetchMeditationVideo { [weak self] result in
            guard let self = self else { return }
            
            DispatchQueue.main.async {
                self.activityIndicator.stopAnimating()
                
                switch result {
                case .success(let video):
                    self.currentVideo = video
                    self.displayVideo(video)
                    TaskStore.shared.saveDateResponse(taskId: self.taskId, dateID: dateID, response: video.videoId) { _ in
                        // Video saved
                    }
                    
                case .failure:
                    self.videoTitleLabel.text = "Failed to load video. Please try again."
                    self.videoTitleLabel.textColor = .systemRed
                    self.videoTitleLabel.isHidden = false
                    self.webView.isHidden = true
                    self.openInSafariButton.isHidden = true
                }
            }
        }
    }
    
    private func displayVideo(_ video: YouTubeVideo) {
        videoTitleLabel.text = video.title.isEmpty ? "Meditation Video" : video.title
        videoTitleLabel.textColor = .label
        videoTitleLabel.isHidden = false
        webView.isHidden = false
        // Always show Safari button as fallback option
        openInSafariButton.isHidden = false
        
        currentVideo = video
        
        // Try loading the embed URL directly
        let embedURLString = "https://www.youtube.com/embed/\(video.videoId)?playsinline=1"
        
        if let embedURL = URL(string: embedURLString) {
            let request = URLRequest(url: embedURL)
            webView.load(request)
        } else {
            // Fallback to HTML method with proper baseURL
            let htmlString = """
            <!DOCTYPE html>
            <html>
            <head>
                <meta name="viewport" content="width=device-width, initial-scale=1.0, user-scalable=no">
                <style>
                    * {
                        margin: 0;
                        padding: 0;
                        box-sizing: border-box;
                    }
                    html, body {
                        width: 100%;
                        height: 100%;
                        overflow: hidden;
                        background-color: #000;
                    }
                    .video-container {
                        position: relative;
                        width: 100%;
                        height: 100%;
                    }
                    iframe {
                        width: 100%;
                        height: 100%;
                        border: none;
                    }
                </style>
            </head>
            <body>
                <div class="video-container">
                    <iframe id="youtube-player" src="\(embedURLString)" 
                            frameborder="0" 
                            allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture" 
                            allowfullscreen>
                    </iframe>
                </div>
            </body>
            </html>
            """
            // Use YouTube domain as baseURL to avoid CORS issues
            if let baseURL = URL(string: "https://www.youtube.com") {
                webView.loadHTMLString(htmlString, baseURL: baseURL)
            } else {
                webView.loadHTMLString(htmlString, baseURL: nil)
            }
        }
    }
    
    @objc private func openInSafariButtonTapped() {
        guard let video = currentVideo else { return }
        let urlString = "https://www.youtube.com/watch?v=\(video.videoId)"
        if let url = URL(string: urlString) {
            UIApplication.shared.open(url)
        }
    }
    
    private func showError153Fallback() {
        videoTitleLabel.text = "Video player error. Tap below to watch in Safari."
        videoTitleLabel.textColor = .systemOrange
        openInSafariButton.isHidden = false
    }
    
    // Actions
    @objc private func backButtonTapped() {
        navigationController?.popViewController(animated: true)
    }
    
    @objc private func homeButtonTapped() {
        navigationController?.popToRootViewController(animated: true)
    }
}

extension MeditationViewController: WKNavigationDelegate {
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        // Detect error 153
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            webView.evaluateJavaScript("document.body.innerText") { result, _ in
                if let text = result as? String {
                    let lowerText = text.lowercased()
                    if lowerText.contains("error 153") || lowerText.contains("playback error") || lowerText.contains("video unavailable") {
                        DispatchQueue.main.async {
                            self.showError153Fallback()
                        }
                    }
                }
            }
        }
    }
    
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        DispatchQueue.main.async {
            self.showError153Fallback()
        }
    }
    
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        DispatchQueue.main.async {
            self.showError153Fallback()
        }
    }
}

