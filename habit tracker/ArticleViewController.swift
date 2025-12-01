import UIKit

class ArticleViewController: UIViewController {
    
    // Properties
    var taskId: String = ""
    var dateID: String? = nil
    
    private var isToday: Bool {
        guard let dateID = dateID else { return true }
        let todayDateID = TaskStore.formatDateID(from: Date())
        return dateID == todayDateID
    }
    
    private var currentArticle: ArticleData?
    
    // UI Elements
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = "Daily Article"
        label.font = UIFont.systemFont(ofSize: 24, weight: .bold)
        label.textColor = .label
        label.textAlignment = .center
        return label
    }()
    
    private let articleTitleLabel: UILabel = {
        let label = UILabel()
        label.text = "Loading article..."
        label.font = UIFont.systemFont(ofSize: 20, weight: .bold)
        label.textColor = .label
        label.textAlignment = .left
        label.numberOfLines = 0
        return label
    }()
    
    private let articleDescriptionLabel: UILabel = {
        let label = UILabel()
        label.text = ""
        label.font = UIFont.systemFont(ofSize: 16, weight: .regular)
        label.textColor = .secondaryLabel
        label.textAlignment = .left
        label.numberOfLines = 0
        return label
    }()
    
    private let containerView: UIView = {
        let view = UIView()
        view.backgroundColor = .systemGray6
        view.layer.cornerRadius = 12
        return view
    }()
    
    private let readArticleButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Read Article", for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 18, weight: .semibold)
        button.backgroundColor = .clear
        button.setTitleColor(.label, for: .normal)
        button.layer.cornerRadius = 8
        button.layer.borderWidth = 1
        button.layer.borderColor = UIColor.label.cgColor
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
        loadArticle()
    }
    
    deinit {
        removeThemeObserver()
    }
    
    // Setup Methods
    private func setupUI() {
        view.backgroundColor = .systemBackground
        title = "Daily Article"
        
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
        
        // UI elements
        view.addSubview(titleLabel)
        view.addSubview(containerView)
        containerView.addSubview(articleTitleLabel)
        containerView.addSubview(articleDescriptionLabel)
        containerView.addSubview(activityIndicator)
        view.addSubview(readArticleButton)
    }
    
    private func setupConstraints() {
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        containerView.translatesAutoresizingMaskIntoConstraints = false
        articleTitleLabel.translatesAutoresizingMaskIntoConstraints = false
        articleDescriptionLabel.translatesAutoresizingMaskIntoConstraints = false
        readArticleButton.translatesAutoresizingMaskIntoConstraints = false
        activityIndicator.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 40),
            titleLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            titleLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            
            containerView.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 40),
            containerView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            containerView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            containerView.heightAnchor.constraint(equalToConstant: 300),
            
            articleTitleLabel.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 20),
            articleTitleLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 20),
            articleTitleLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -20),
            
            articleDescriptionLabel.topAnchor.constraint(equalTo: articleTitleLabel.bottomAnchor, constant: 16),
            articleDescriptionLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 20),
            articleDescriptionLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -20),
            articleDescriptionLabel.bottomAnchor.constraint(lessThanOrEqualTo: containerView.bottomAnchor, constant: -20),
            
            activityIndicator.centerXAnchor.constraint(equalTo: containerView.centerXAnchor),
            activityIndicator.centerYAnchor.constraint(equalTo: containerView.centerYAnchor),
            
            readArticleButton.topAnchor.constraint(equalTo: containerView.bottomAnchor, constant: 30),
            readArticleButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            readArticleButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            readArticleButton.heightAnchor.constraint(equalToConstant: 50)
        ])
    }
    
    private func setupActions() {
        readArticleButton.addTarget(self, action: #selector(readArticleButtonTapped), for: .touchUpInside)
    }
    
    private func loadArticle() {
        let targetDateID = dateID ?? TaskStore.formatDateID(from: Date())
        
        if taskId.isEmpty {
            let articleTask = TaskStore.shared.activeTasks().first { task in
                task.task.localizedCaseInsensitiveContains("article")
            }
            guard let articleId = articleTask?.id else {
                articleTitleLabel.text = "Article task not found."
                articleTitleLabel.textColor = .secondaryLabel
                return
            }
            taskId = articleId
        }
        
        // Check if article already exists
        TaskStore.shared.checkDateResponse(taskId: taskId, dateID: targetDateID) { [weak self] hasResponse, response in
            guard let self = self else { return }
            
            if hasResponse, let savedData = response, !savedData.isEmpty {
                // Parse saved article data (stored as JSON string)
                if let data = savedData.data(using: .utf8),
                   let json = try? JSONSerialization.jsonObject(with: data) as? [String: String],
                   let title = json["title"],
                   let description = json["description"],
                   let url = json["url"] {
                    let article = ArticleData(title: title, description: description, url: url)
                    self.displayArticle(article)
                }
            } else if self.isToday {
                // Fetch new article (today)
                self.fetchAndDisplayArticle(dateID: targetDateID)
            } else {
                // For past dates
                DispatchQueue.main.async {
                    self.articleTitleLabel.text = "No article for this date."
                    self.articleTitleLabel.textColor = .secondaryLabel
                    self.articleDescriptionLabel.text = ""
                    self.readArticleButton.isHidden = true
                    self.activityIndicator.stopAnimating()
                }
            }
        }
    }
    
    private func fetchAndDisplayArticle(dateID: String) {
        activityIndicator.startAnimating()
        articleTitleLabel.text = "Loading article..."
        articleDescriptionLabel.text = ""
        readArticleButton.isEnabled = false
        
        TaskStore.shared.fetchRandomArticle { [weak self] result in
            guard let self = self else { return }
            
            DispatchQueue.main.async {
                self.activityIndicator.stopAnimating()
                
                switch result {
                case .success(let article):
                    self.currentArticle = article
                    self.displayArticle(article)
                    self.readArticleButton.isEnabled = true
                    
                case .failure(_):
                    self.articleTitleLabel.text = "Failed to load article. Please try again."
                    self.articleTitleLabel.textColor = .systemRed
                    self.articleDescriptionLabel.text = ""
                    self.readArticleButton.isEnabled = false
                }
            }
        }
    }
    
    private func displayArticle(_ article: ArticleData) {
        articleTitleLabel.text = article.title
        articleTitleLabel.textColor = .label
        articleDescriptionLabel.text = article.description
    }
    
    @objc private func readArticleButtonTapped() {
        guard let article = currentArticle else { return }
        
        // Open article in Safari
        if let url = URL(string: article.url) {
            UIApplication.shared.open(url)
            
            // Save the article entry (only when read button is clicked)
            let todayDateID = dateID ?? TaskStore.formatDateID(from: Date())
            
            // Store article as JSON string
            let articleDict: [String: String] = [
                "title": article.title,
                "description": article.description,
                "url": article.url
            ]
            
            if let jsonData = try? JSONSerialization.data(withJSONObject: articleDict),
               let jsonString = String(data: jsonData, encoding: .utf8) {
                TaskStore.shared.saveDateResponse(taskId: taskId, dateID: todayDateID, response: jsonString) { _ in
                }
            }
        }
    }
    
    // Actions
    @objc private func backButtonTapped() {
        navigationController?.popViewController(animated: true)
    }
    
    @objc private func homeButtonTapped() {
        navigationController?.popToRootViewController(animated: true)
    }
}

