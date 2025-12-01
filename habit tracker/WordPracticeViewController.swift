import UIKit

class WordPracticeViewController: UIViewController {
    
    // Properties
    var taskId: String = ""
    var dateID: String? = nil
    
    private var isToday: Bool {
        guard let dateID = dateID else { return true }
        let todayDateID = TaskStore.formatDateID(from: Date())
        return dateID == todayDateID
    }
    
    private var currentWord: WordOfTheDay?
    private var isFlipped = false
    private var hasFlipped = false

    // Encoded json for storing word
    private struct SavedWordEntry: Codable {
        let word: String
        let definitions: [WordDefinition]
    }
    
    // UI Elements
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = "Word of the Day"
        label.font = UIFont.systemFont(ofSize: 24, weight: .bold)
        label.textColor = .label
        label.textAlignment = .center
        return label
    }()
    
    // Flashcard container
    private let cardContainer: UIView = {
        let view = UIView()
        view.backgroundColor = .systemGray6
        view.layer.cornerRadius = 16
        view.layer.shadowColor = UIColor.black.cgColor
        view.layer.shadowOffset = CGSize(width: 0, height: 2)
        view.layer.shadowOpacity = 0.1
        view.layer.shadowRadius = 8
        return view
    }()
    
    // Front of card (word)
    private let frontView: UIView = {
        let view = UIView()
        view.backgroundColor = .clear
        return view
    }()
    
    private let wordLabel: UILabel = {
        let label = UILabel()
        label.text = "Loading..."
        label.font = UIFont.systemFont(ofSize: 48, weight: .bold)
        label.textColor = .label
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()
    
    private let tapHintLabel: UILabel = {
        let label = UILabel()
        label.text = "Tap to see definition"
        label.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        label.textColor = .secondaryLabel
        label.textAlignment = .center
        return label
    }()
    
    // Back of card (definitions)
    private let backView: UIView = {
        let view = UIView()
        view.backgroundColor = .clear
        view.isHidden = true
        return view
    }()
    
    private let definitionScrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.showsVerticalScrollIndicator = true
        return scrollView
    }()
    
    private let definitionContentView: UIView = {
        let view = UIView()
        return view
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
        setupThemeSupport()
        setupActions()
        loadWord()
    }
    
    deinit {
        removeThemeObserver()
    }
    
    override func applyThemeToSubviews() {
        super.applyThemeToSubviews()
        let theme = ThemeManager.shared.currentTheme
        cardContainer.backgroundColor = theme.primaryButtonColor.withAlphaComponent(0.1)
        frontView.backgroundColor = theme.primaryButtonColor.withAlphaComponent(0.1)
        backView.backgroundColor = theme.primaryButtonColor.withAlphaComponent(0.1)
    }
    
    // Setup Methods
    private func setupUI() {
        view.backgroundColor = .systemBackground
        title = "Word of the Day"
        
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
        view.addSubview(cardContainer)
        view.addSubview(activityIndicator)
        
        cardContainer.addSubview(frontView)
        cardContainer.addSubview(backView)
        
        frontView.addSubview(wordLabel)
        frontView.addSubview(tapHintLabel)
        
        backView.addSubview(definitionScrollView)
        definitionScrollView.addSubview(definitionContentView)
    }
    
    private func setupConstraints() {
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        cardContainer.translatesAutoresizingMaskIntoConstraints = false
        frontView.translatesAutoresizingMaskIntoConstraints = false
        backView.translatesAutoresizingMaskIntoConstraints = false
        wordLabel.translatesAutoresizingMaskIntoConstraints = false
        tapHintLabel.translatesAutoresizingMaskIntoConstraints = false
        definitionScrollView.translatesAutoresizingMaskIntoConstraints = false
        definitionContentView.translatesAutoresizingMaskIntoConstraints = false
        activityIndicator.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 40),
            titleLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            titleLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            
            cardContainer.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 40),
            cardContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            cardContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            cardContainer.heightAnchor.constraint(equalToConstant: 400),
            
            frontView.topAnchor.constraint(equalTo: cardContainer.topAnchor),
            frontView.leadingAnchor.constraint(equalTo: cardContainer.leadingAnchor),
            frontView.trailingAnchor.constraint(equalTo: cardContainer.trailingAnchor),
            frontView.bottomAnchor.constraint(equalTo: cardContainer.bottomAnchor),
            
            backView.topAnchor.constraint(equalTo: cardContainer.topAnchor),
            backView.leadingAnchor.constraint(equalTo: cardContainer.leadingAnchor),
            backView.trailingAnchor.constraint(equalTo: cardContainer.trailingAnchor),
            backView.bottomAnchor.constraint(equalTo: cardContainer.bottomAnchor),
            
            wordLabel.centerXAnchor.constraint(equalTo: frontView.centerXAnchor),
            wordLabel.centerYAnchor.constraint(equalTo: frontView.centerYAnchor, constant: -20),
            wordLabel.leadingAnchor.constraint(greaterThanOrEqualTo: frontView.leadingAnchor, constant: 20),
            wordLabel.trailingAnchor.constraint(lessThanOrEqualTo: frontView.trailingAnchor, constant: -20),
            
            tapHintLabel.topAnchor.constraint(equalTo: wordLabel.bottomAnchor, constant: 20),
            tapHintLabel.centerXAnchor.constraint(equalTo: frontView.centerXAnchor),
            
            definitionScrollView.topAnchor.constraint(equalTo: backView.topAnchor, constant: 20),
            definitionScrollView.leadingAnchor.constraint(equalTo: backView.leadingAnchor, constant: 20),
            definitionScrollView.trailingAnchor.constraint(equalTo: backView.trailingAnchor, constant: -20),
            definitionScrollView.bottomAnchor.constraint(equalTo: backView.bottomAnchor, constant: -20),
            
            definitionContentView.topAnchor.constraint(equalTo: definitionScrollView.topAnchor),
            definitionContentView.leadingAnchor.constraint(equalTo: definitionScrollView.leadingAnchor),
            definitionContentView.trailingAnchor.constraint(equalTo: definitionScrollView.trailingAnchor),
            definitionContentView.bottomAnchor.constraint(equalTo: definitionScrollView.bottomAnchor),
            definitionContentView.widthAnchor.constraint(equalTo: definitionScrollView.widthAnchor),
            
            activityIndicator.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            activityIndicator.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
    }
    
    private func setupActions() {
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(cardTapped))
        cardContainer.addGestureRecognizer(tapGesture)
        cardContainer.isUserInteractionEnabled = true
    }
    
    private func loadWord() {
        let targetDateID = dateID ?? TaskStore.formatDateID(from: Date())
        
        if taskId.isEmpty {
            let activeTasks = TaskStore.shared.activeTasks()
            let wordTask = activeTasks.first { task in
                task.task.localizedCaseInsensitiveContains("word")
            }
            guard let wordId = wordTask?.id else {
                DispatchQueue.main.async {
                    self.activityIndicator.stopAnimating()
                    self.wordLabel.text = "Word task not found."
                    self.wordLabel.textColor = .secondaryLabel
                }
                return
            }
            taskId = wordId
        }
        
        // Check if word already saved
        TaskStore.shared.checkDateResponse(taskId: taskId, dateID: targetDateID) { [weak self] hasResponse, response in
            guard let self = self else { return }
            
            DispatchQueue.main.async {
                // If saved, parse and display
                if hasResponse, let saved = response, !saved.isEmpty,
                   let savedWord = self.decodeSavedWord(from: saved) {
                    self.currentWord = savedWord
                    self.displayWord(savedWord)
                    self.activityIndicator.stopAnimating()
                } else {
                    if self.isToday {
                        // Fetch word (today)
                        self.fetchAndDisplayWord(dateID: targetDateID)
                    } else {
                        // For past dates
                        self.wordLabel.text = "No word saved for this date."
                        self.wordLabel.textColor = .secondaryLabel
                        self.activityIndicator.stopAnimating()
                    }
                }
            }
        }
    }
    
    private func fetchAndDisplayWord(dateID: String) {
        DispatchQueue.main.async {
            self.activityIndicator.startAnimating()
            self.wordLabel.text = "Loading word..."
            self.tapHintLabel.isHidden = true
        }
        
        TaskStore.shared.fetchWordOfTheDay { [weak self] result in
            guard let self = self else { return }
            
            DispatchQueue.main.async {
                self.activityIndicator.stopAnimating()
                
                switch result {
                case .success(let word):
                    self.currentWord = word
                    self.displayWord(word)
                case .failure(let error):
                    self.wordLabel.text = "Failed to load word. Please try again."
                    self.wordLabel.textColor = .systemRed
                    print("Error fetching word: \(error.localizedDescription)")
                }
            }
        }
    }
    
    private func displayWord(_ word: WordOfTheDay) {
        wordLabel.text = word.word
        wordLabel.textColor = .label
        tapHintLabel.isHidden = false
        
        // Group definitions by part of speech
        var definitionsByPOS: [String: [String]] = [:]
        for definition in word.definitions {
            let pos = definition.partOfSpeech.isEmpty ? "definition" : definition.partOfSpeech
            if definitionsByPOS[pos] == nil {
                definitionsByPOS[pos] = []
            }
            definitionsByPOS[pos]?.append(definition.text)
        }
        
        definitionContentView.subviews.forEach { $0.removeFromSuperview() }
        
        // Definition labels
        var lastView: UIView?
        var topConstraint: NSLayoutConstraint?
        
        for (pos, definitions) in definitionsByPOS.sorted(by: { $0.key < $1.key }) {
            // Part of speech label
            let posLabel = UILabel()
            posLabel.text = pos.capitalized
            posLabel.font = UIFont.systemFont(ofSize: 18, weight: .bold)
            posLabel.textColor = .label
            posLabel.numberOfLines = 0
            definitionContentView.addSubview(posLabel)
            posLabel.translatesAutoresizingMaskIntoConstraints = false
            
            if let last = lastView {
                topConstraint = posLabel.topAnchor.constraint(equalTo: last.bottomAnchor, constant: 16)
            } else {
                topConstraint = posLabel.topAnchor.constraint(equalTo: definitionContentView.topAnchor)
            }
            topConstraint?.isActive = true
            posLabel.leadingAnchor.constraint(equalTo: definitionContentView.leadingAnchor).isActive = true
            posLabel.trailingAnchor.constraint(equalTo: definitionContentView.trailingAnchor).isActive = true
            
            lastView = posLabel
            
            // Definition texts
            for (index, defText) in definitions.enumerated() {
                let defLabel = UILabel()
                defLabel.text = "\(index + 1). \(defText)"
                defLabel.font = UIFont.systemFont(ofSize: 16, weight: .regular)
                defLabel.textColor = .secondaryLabel
                defLabel.numberOfLines = 0
                definitionContentView.addSubview(defLabel)
                defLabel.translatesAutoresizingMaskIntoConstraints = false
                
                defLabel.topAnchor.constraint(equalTo: lastView!.bottomAnchor, constant: 8).isActive = true
                defLabel.leadingAnchor.constraint(equalTo: definitionContentView.leadingAnchor, constant: 16).isActive = true
                defLabel.trailingAnchor.constraint(equalTo: definitionContentView.trailingAnchor).isActive = true
                
                lastView = defLabel
            }
        }
        
        if let last = lastView {
            last.bottomAnchor.constraint(equalTo: definitionContentView.bottomAnchor, constant: -20).isActive = true
        }
    }
    
    @objc private func cardTapped() {
        guard currentWord != nil else { return }
        
        // Flip or flip back
        if !isFlipped {
            flipCard()
            // Mark completed when flipped
            if !hasFlipped && isToday {
                hasFlipped = true
                let todayDateID = TaskStore.formatDateID(from: Date())
                // Check if already completed today before saving
                TaskStore.shared.checkDateResponse(taskId: taskId, dateID: todayDateID) { alreadyCompleted, _ in
                    if !alreadyCompleted {
                        self.saveCurrentWord(for: todayDateID)
                    }
                }
            }
        } else {
            flipCard()
        }
    }
    
    private func flipCard() {
        isFlipped.toggle()
        
        UIView.transition(with: cardContainer, duration: 0.6, options: [.transitionFlipFromRight, .showHideTransitionViews], animations: {
            self.frontView.isHidden = self.isFlipped
            self.backView.isHidden = !self.isFlipped
        }, completion: nil)
    }

    // Persistence Helpers
    
    // Encode word and definition into json to save
    private func saveCurrentWord(for dateID: String) {
        guard let currentWord = currentWord else { return }
        
        let entry = SavedWordEntry(word: currentWord.word, definitions: currentWord.definitions)
        if let data = try? JSONEncoder().encode(entry),
           let jsonString = String(data: data, encoding: .utf8) {
            TaskStore.shared.saveDateResponse(taskId: self.taskId, dateID: dateID, response: jsonString) { _ in
            }
        } else {
            // Fallback
            TaskStore.shared.saveDateResponse(taskId: self.taskId, dateID: dateID, response: currentWord.word) { _ in
            }
        }
    }
    
    // Decode json response to word page format
    private func decodeSavedWord(from response: String) -> WordOfTheDay? {
        if let data = response.data(using: .utf8),
           let entry = try? JSONDecoder().decode(SavedWordEntry.self, from: data) {
            return WordOfTheDay(word: entry.word, definitions: entry.definitions)
        }
        // Fallback
        guard !response.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return WordOfTheDay(word: response, definitions: [])
    }
    
    // Actions
    @objc private func backButtonTapped() {
        navigationController?.popViewController(animated: true)
    }
    
    @objc private func homeButtonTapped() {
        navigationController?.popToRootViewController(animated: true)
    }
}
