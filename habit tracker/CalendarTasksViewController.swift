import UIKit

class CalendarTasksViewController: UIViewController {
    
    var selectedDate: String = "Unknown" // Format: yyyy-MM-dd
    
    // UI Elements
    private let dateLabel: UILabel = {
        let label = UILabel()
        label.text = "DATE"
        label.font = UIFont.systemFont(ofSize: 24, weight: .bold)
        label.textColor = .label
        label.textAlignment = .center
        return label
    }()
    
    private var taskButtons: [String: UIButton] = [:]
    private var taskItems: [TaskItem] = []
    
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
        updateDateLabel()
        loadTasks()
        NotificationCenter.default.addObserver(self, selector: #selector(tasksUpdated), name: .tasksUpdated, object: nil)
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
        removeThemeObserver()
    }
    
    // Setup Methods
    private func setupUI() {
        view.backgroundColor = .systemBackground
        title = "Tasks for Date"
        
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
        contentView.addSubview(dateLabel)
        contentView.addSubview(stackView)
    }
    
    private func setupConstraints() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        contentView.translatesAutoresizingMaskIntoConstraints = false
        dateLabel.translatesAutoresizingMaskIntoConstraints = false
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
            
            dateLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 40),
            dateLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            dateLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            
            stackView.topAnchor.constraint(equalTo: dateLabel.bottomAnchor, constant: 40),
            stackView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            stackView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            stackView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -20)
        ])
    }
    
    private func updateDateLabel() {
        // Convert yyyy-MM-dd to readable format
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        if let date = formatter.date(from: selectedDate) {
            formatter.dateStyle = .full
            dateLabel.text = formatter.string(from: date)
        } else {
            dateLabel.text = "Tasks for \(selectedDate)"
        }
    }
    
    @objc private func tasksUpdated() {
        loadTasks()
    }
    
    private func loadTasks() {
        stackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        taskButtons.removeAll()
        taskItems = []
        
        let activeTasks = TaskStore.shared.activeTasks()
        guard !activeTasks.isEmpty else {
            let label = UILabel()
            label.text = "No active tasks for this date."
            label.font = UIFont.systemFont(ofSize: 16)
            label.textColor = .secondaryLabel
            label.textAlignment = .center
            stackView.addArrangedSubview(label)
            return
        }
        
        taskItems = activeTasks
        guard let dateID = TaskStore.convertToDateID(from: selectedDate) else {
            return
        }
        
        // Check each task for date response
        let group = DispatchGroup()
        var taskStates: [String: (hasResponse: Bool, response: String?)] = [:]
        
        for task in activeTasks {
            group.enter()
            TaskStore.shared.checkDateResponse(taskId: task.id, dateID: dateID) { hasResponse, response in
                taskStates[task.id] = (hasResponse, response)
                group.leave()
            }
        }
        
        group.notify(queue: .main) { [weak self] in
            guard let self = self else { return }
            for task in activeTasks {
                let state = taskStates[task.id] ?? (false, nil)
                let button = self.createTaskButton(task: task, hasResponse: state.hasResponse)
                button.heightAnchor.constraint(equalToConstant: 60).isActive = true
                self.taskButtons[task.id] = button
                
                if state.hasResponse {
                    button.addAction(UIAction { [weak self] _ in
                        self?.navigateToEntry(task: task, dateID: dateID, response: state.response)
                    }, for: .touchUpInside)
                }
                
                self.stackView.addArrangedSubview(button)
            }
        }
    }
    
    private func createTaskButton(task: TaskItem, hasResponse: Bool) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(task.task, for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 18, weight: .medium)
        button.setTitleColor(.label, for: .normal)
        let theme = ThemeManager.shared.currentTheme
        button.backgroundColor = theme.primaryButtonColor.withAlphaComponent(0.3)
        button.layer.cornerRadius = 12
        button.contentHorizontalAlignment = .left
        button.titleEdgeInsets = UIEdgeInsets(top: 0, left: 20, bottom: 0, right: 0)
        button.isEnabled = hasResponse
        
        // Green icon
        let iconName = hasResponse ? "checkmark" : "xmark"
        let iconColor = hasResponse ? UIColor.systemGreen : UIColor.systemRed
        let iconView = UIImageView(image: UIImage(systemName: iconName))
        iconView.tintColor = iconColor
        iconView.translatesAutoresizingMaskIntoConstraints = false
        button.addSubview(iconView)
        
        NSLayoutConstraint.activate([
            iconView.trailingAnchor.constraint(equalTo: button.trailingAnchor, constant: -20),
            iconView.centerYAnchor.constraint(equalTo: button.centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 20),
            iconView.heightAnchor.constraint(equalToConstant: 20)
        ])
        
        if !hasResponse {
            button.alpha = 0.6
        }
        
        return button
    }
    
    private func navigateToEntry(task: TaskItem, dateID: String, response: String?) {
        // Route based on task name
        let entryVC: UIViewController
        if task.task.localizedCaseInsensitiveContains("journal") {
            let journalVC = JournalEntryViewController()
            journalVC.taskId = task.id
            journalVC.dateID = dateID
            entryVC = journalVC
        } else if task.task.localizedCaseInsensitiveContains("affirmation") {
            let affirmationsVC = AffirmationsViewController()
            affirmationsVC.taskId = task.id
            affirmationsVC.dateID = dateID
            entryVC = affirmationsVC
        } else if task.task.localizedCaseInsensitiveContains("fact") {
            let factVC = FactOfTheDayViewController()
            factVC.taskId = task.id
            factVC.dateID = dateID
            entryVC = factVC
        } else if task.task.localizedCaseInsensitiveContains("grateful") {
            let gratitudeVC = GratitudeViewController()
            gratitudeVC.taskId = task.id
            gratitudeVC.dateID = dateID
            entryVC = gratitudeVC
        } else if task.task.localizedCaseInsensitiveContains("article") {
            let articleVC = ArticleViewController()
            articleVC.taskId = task.id
            articleVC.dateID = dateID
            entryVC = articleVC
        } else if task.task.localizedCaseInsensitiveContains("meditate") {
            let meditationVC = MeditationViewController()
            meditationVC.taskId = task.id
            meditationVC.dateID = dateID
            entryVC = meditationVC
        } else if task.task.localizedCaseInsensitiveContains("yoga") {
            let yogaVC = YogaViewController()
            yogaVC.taskId = task.id
            yogaVC.dateID = dateID
            entryVC = yogaVC
        } else if task.task.localizedCaseInsensitiveContains("song") {
            let songVC = SongViewController()
            songVC.taskId = task.id
            songVC.dateID = dateID
            entryVC = songVC
        } else if task.task.localizedCaseInsensitiveContains("exercise") || task.task.localizedCaseInsensitiveContains("workout") {
            let exerciseVC = ExerciseViewController()
            exerciseVC.taskId = task.id
            exerciseVC.dateID = dateID
            entryVC = exerciseVC
        } else if task.task.localizedCaseInsensitiveContains("word") {
            entryVC = WordPracticeViewController()
        } else {
            entryVC = ViewController()
        }
        navigationController?.pushViewController(entryVC, animated: true)
    }
    
    // Actions
    @objc private func backButtonTapped() {
        navigationController?.popViewController(animated: true)
    }
    
    @objc private func homeButtonTapped() {
        navigationController?.popToRootViewController(animated: true)
    }
}
