import UIKit

class HistoryDatesViewController: UIViewController {
    
    var taskId: String = ""
    var taskName: String = "Task"
    
    // UI Elements
    private let taskLabel: UILabel = {
        let label = UILabel()
        label.text = "Task"
        label.font = UIFont.systemFont(ofSize: 24, weight: .bold)
        label.textColor = .label
        label.textAlignment = .center
        return label
    }()
    
    private let subtitleLabel: UILabel = {
        let label = UILabel()
        label.text = "Select date to view entry"
        label.font = UIFont.systemFont(ofSize: 16, weight: .medium)
        label.textColor = .secondaryLabel
        label.textAlignment = .center
        return label
    }()
    
    private var dateButtons: [String: UIButton] = [:]
    
    private let stackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 16
        stackView.distribution = .fillEqually
        return stackView
    }()
    
    private let scrollView = UIScrollView()
    private let contentView = UIView()

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupConstraints()
        setupThemeSupport()
        updateTaskLabel()
        loadDates()
    }
    
    deinit {
        removeThemeObserver()
    }
    
    override func applyThemeToSubviews() {
        super.applyThemeToSubviews()
        let theme = ThemeManager.shared.currentTheme
        
        for (_, button) in dateButtons {
            button.backgroundColor = theme.primaryButtonColor.withAlphaComponent(0.3)
        }
    }
    
    // Setup Methods
    private func setupUI() {
        view.backgroundColor = .systemBackground
        title = "History Dates"
        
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
        
        view.addSubview(scrollView)
        scrollView.addSubview(contentView)
        contentView.addSubview(taskLabel)
        contentView.addSubview(subtitleLabel)
        contentView.addSubview(stackView)
    }
    
    private func setupConstraints() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        contentView.translatesAutoresizingMaskIntoConstraints = false
        taskLabel.translatesAutoresizingMaskIntoConstraints = false
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        stackView.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            
            contentView.topAnchor.constraint(equalTo: scrollView.topAnchor),
            contentView.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
            contentView.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            contentView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            contentView.widthAnchor.constraint(equalTo: scrollView.widthAnchor),
            
            taskLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 40),
            taskLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            taskLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            
            subtitleLabel.topAnchor.constraint(equalTo: taskLabel.bottomAnchor, constant: 10),
            subtitleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            subtitleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            
            stackView.topAnchor.constraint(equalTo: subtitleLabel.bottomAnchor, constant: 40),
            stackView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            stackView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            stackView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -20)
        ])
    }
    
    private func updateTaskLabel() {
        taskLabel.text = taskName
    }
    
    private func loadDates() {
        guard !taskId.isEmpty else {
            let label = UILabel()
            label.text = "No task selected."
            label.font = UIFont.systemFont(ofSize: 16)
            label.textColor = .secondaryLabel
            label.textAlignment = .center
            stackView.addArrangedSubview(label)
            return
        }
        
        TaskStore.shared.getDatesForTask(taskId: taskId) { [weak self] dateIDs in
            DispatchQueue.main.async {
                self?.displayDates(dateIDs)
            }
        }
    }
    
    private func displayDates(_ dateIDs: [String]) {
        stackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        dateButtons.removeAll()
        
        guard !dateIDs.isEmpty else {
            let label = UILabel()
            label.text = "No entries found for this task."
            label.font = UIFont.systemFont(ofSize: 16)
            label.textColor = .secondaryLabel
            label.textAlignment = .center
            stackView.addArrangedSubview(label)
            return
        }
        
        for dateID in dateIDs {
            let button = createDateButton(dateID: dateID)
            button.heightAnchor.constraint(equalToConstant: 60).isActive = true
            dateButtons[dateID] = button
            
            button.addAction(UIAction { [weak self] _ in
                self?.navigateToEntry(dateID: dateID)
            }, for: .touchUpInside)
            
            stackView.addArrangedSubview(button)
        }
    }
    
    // Helper Methods
    private func createDateButton(dateID: String) -> UIButton {
        let button = UIButton(type: .system)
        
        // Format dateID (mm-dd-yyyy) for display
        let formatter = DateFormatter()
        formatter.dateFormat = "MM-dd-yyyy"
        if let date = formatter.date(from: dateID) {
            formatter.dateStyle = .full
            button.setTitle(formatter.string(from: date), for: .normal)
        } else {
            button.setTitle(dateID, for: .normal)
        }
        
        button.titleLabel?.font = UIFont.systemFont(ofSize: 18, weight: .medium)
        button.setTitleColor(.label, for: .normal)
        let theme = ThemeManager.shared.currentTheme
        button.backgroundColor = theme.primaryButtonColor.withAlphaComponent(0.3)
        button.layer.cornerRadius = 12
        button.contentHorizontalAlignment = .left
        button.titleEdgeInsets = UIEdgeInsets(top: 0, left: 20, bottom: 0, right: 0)
        
        let checkmarkImageView = UIImageView(image: UIImage(systemName: "checkmark"))
        checkmarkImageView.tintColor = .systemGreen
        checkmarkImageView.translatesAutoresizingMaskIntoConstraints = false
        button.addSubview(checkmarkImageView)
        
        NSLayoutConstraint.activate([
            checkmarkImageView.trailingAnchor.constraint(equalTo: button.trailingAnchor, constant: -20),
            checkmarkImageView.centerYAnchor.constraint(equalTo: button.centerYAnchor),
            checkmarkImageView.widthAnchor.constraint(equalToConstant: 20),
            checkmarkImageView.heightAnchor.constraint(equalToConstant: 20)
        ])
        
        return button
    }
    
    // Actions
    @objc private func backButtonTapped() {
        navigationController?.popViewController(animated: true)
    }
    
    @objc private func homeButtonTapped() {
        navigationController?.popToRootViewController(animated: true)
    }
    
    private func navigateToEntry(dateID: String) {
        // Route based on task name
        let entryVC: UIViewController
        if taskName.localizedCaseInsensitiveContains("journal") {
            let journalVC = JournalEntryViewController()
            journalVC.taskId = taskId
            journalVC.dateID = dateID
            entryVC = journalVC
        } else if taskName.localizedCaseInsensitiveContains("affirmation") {
            let affirmationsVC = AffirmationsViewController()
            affirmationsVC.taskId = taskId
            affirmationsVC.dateID = dateID
            entryVC = affirmationsVC
        } else if taskName.localizedCaseInsensitiveContains("fact") {
            let factVC = FactOfTheDayViewController()
            factVC.taskId = taskId
            factVC.dateID = dateID
            entryVC = factVC
        } else if taskName.localizedCaseInsensitiveContains("grateful") {
            let gratitudeVC = GratitudeViewController()
            gratitudeVC.taskId = taskId
            gratitudeVC.dateID = dateID
            entryVC = gratitudeVC
        } else if taskName.localizedCaseInsensitiveContains("article") {
            let articleVC = ArticleViewController()
            articleVC.taskId = taskId
            articleVC.dateID = dateID
            entryVC = articleVC
        } else if taskName.localizedCaseInsensitiveContains("meditate") {
            let meditationVC = MeditationViewController()
            meditationVC.taskId = taskId
            meditationVC.dateID = dateID
            entryVC = meditationVC
        } else if taskName.localizedCaseInsensitiveContains("yoga") {
            let yogaVC = YogaViewController()
            yogaVC.taskId = taskId
            yogaVC.dateID = dateID
            entryVC = yogaVC
        } else if taskName.localizedCaseInsensitiveContains("song") {
            let songVC = SongViewController()
            songVC.taskId = taskId
            songVC.dateID = dateID
            entryVC = songVC
        } else if taskName.localizedCaseInsensitiveContains("exercise") || taskName.localizedCaseInsensitiveContains("workout") {
            let exerciseVC = ExerciseViewController()
            exerciseVC.taskId = taskId
            exerciseVC.dateID = dateID
            entryVC = exerciseVC
        } else if taskName.localizedCaseInsensitiveContains("word") {
            let wordVC = WordPracticeViewController()
            wordVC.taskId = taskId
            wordVC.dateID = dateID
            entryVC = wordVC
        } else {
            entryVC = ViewController()
        }
        navigationController?.pushViewController(entryVC, animated: true)
    }
}
