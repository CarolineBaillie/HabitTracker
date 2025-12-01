import UIKit
import FirebaseAuth

class ViewController: UIViewController {
    
    // Popup Queue
    private enum PopupType {
        case allTasksCompleted
        case randomBonusXP(amount: Int)
        case badgeUnlocked(name: String, desc: String)
    }
    
    private var popupQueue: [PopupType] = []
    private var isShowingPopup = false
    
    // UI Elements
    private let scrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.showsVerticalScrollIndicator = true
        return scrollView
    }()
    
    private let contentView = UIView()
    
    private let totalTrackerButton: UIButton = {
        let button = UIButton(type: .system)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 24, weight: .bold)
        button.backgroundColor = .systemBlue
        button.setTitleColor(.white, for: .normal)
        button.layer.cornerRadius = 12
        return button
    }()
    
    private let streakLabel: UILabel = {
        let label = UILabel()
        label.text = "Total Streak: 0"
        label.font = UIFont.systemFont(ofSize: 18, weight: .semibold)
        label.textAlignment = .center
        return label
    }()
    
    private let progressBarContainer: UIView = {
        let view = UIView()
        view.backgroundColor = .systemGray5
        view.layer.cornerRadius = 12
        view.clipsToBounds = true
        return view
    }()
    
    private let progressBarFill: UIView = {
        let view = UIView()
        view.backgroundColor = .systemBlue
        return view
    }()
    
    private let progressLabel: UILabel = {
        let label = UILabel()
        label.text = "Today's Tasks 0%"
        label.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
        label.textColor = .white
        label.textAlignment = .center
        return label
    }()
    
    private let habitsStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 16
        stackView.distribution = .fill
        return stackView
    }()
    private var habitButtons: [UIButton] = []
    private var progressBarWidthConstraint: NSLayoutConstraint?

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupConstraints()
        setupActions()
        setupThemeSupport()
        TaskStore.shared.getActiveThemeKey { [weak self] key in
            DispatchQueue.main.async {
                ThemeManager.shared.setTheme(key: key)
                self?.reloadHabits()
            }
        }
        checkAuthenticationState()
        loadUsername()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        checkAuthenticationState()
        loadTotalStreak()
        checkRandomBonusXP()
        loadUsername()
        updateProgressBar()
        updateCalendarButton()
        updateCheckmarks()
        TaskStore.shared.checkStreakOnAppLaunch()
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        DispatchQueue.main.async { [weak self] in
            self?.showNextPopupIfNeeded()
        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
        removeThemeObserver()
    }
    
    override func applyThemeToSubviews() {
        super.applyThemeToSubviews()
        let theme = ThemeManager.shared.currentTheme
        navigationItem.rightBarButtonItem?.tintColor = theme.primaryButtonColor
        totalTrackerButton.backgroundColor = theme.primaryButtonColor
        totalTrackerButton.setTitleColor(.white, for: .normal)
        streakLabel.textColor = theme.primaryTextColor
        progressBarFill.backgroundColor = theme.primaryButtonColor
        scrollView.backgroundColor = theme.backgroundColor
        contentView.backgroundColor = theme.backgroundColor
        
        for (_, button) in habitButtons.enumerated() {
            button.backgroundColor = theme.primaryButtonColor.withAlphaComponent(0.3)
        }
    }
    
    // Setup Methods
    private func setupUI() {
        // Settings button
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "gearshape"),
            style: .plain,
            target: self,
            action: #selector(settingsButtonTapped)
        )
        
        // Main content and views
        view.addSubview(scrollView)
        scrollView.addSubview(contentView)
        contentView.addSubview(totalTrackerButton)
        contentView.addSubview(streakLabel)
        contentView.addSubview(progressBarContainer)
        progressBarContainer.addSubview(progressBarFill)
        progressBarContainer.addSubview(progressLabel)
        contentView.addSubview(habitsStackView)
        
        loadTotalStreak()
        updateCalendarButton()
        
        // Setup notifications
        NotificationCenter.default.addObserver(self, selector: #selector(tasksUpdated), name: .tasksUpdated, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(streaksUpdated), name: .streaksUpdated, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(allTasksCompleted), name: .allTasksCompleted, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(randomBonusXP), name: .randomBonusXP, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(badgeUnlocked), name: .badgeUnlocked, object: nil)
        
        // Update checkmarks when view appears
        NotificationCenter.default.addObserver(self, selector: #selector(updateCheckmarks), name: UIApplication.willEnterForegroundNotification, object: nil)
    }
    
    private func setupConstraints() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        contentView.translatesAutoresizingMaskIntoConstraints = false
        totalTrackerButton.translatesAutoresizingMaskIntoConstraints = false
        streakLabel.translatesAutoresizingMaskIntoConstraints = false
        habitsStackView.translatesAutoresizingMaskIntoConstraints = false
        progressBarContainer.translatesAutoresizingMaskIntoConstraints = false
        progressBarFill.translatesAutoresizingMaskIntoConstraints = false
        progressLabel.translatesAutoresizingMaskIntoConstraints = false
        progressBarWidthConstraint = progressBarFill.widthAnchor.constraint(equalTo: progressBarContainer.widthAnchor, multiplier: 0.0)
        progressBarWidthConstraint?.isActive = true
        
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
            
            totalTrackerButton.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 20),
            totalTrackerButton.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            totalTrackerButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            totalTrackerButton.heightAnchor.constraint(equalToConstant: 60),
            
            streakLabel.topAnchor.constraint(equalTo: totalTrackerButton.bottomAnchor, constant: 16),
            streakLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            streakLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            
            progressBarContainer.topAnchor.constraint(equalTo: streakLabel.bottomAnchor, constant: 20),
            progressBarContainer.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            progressBarContainer.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            progressBarContainer.heightAnchor.constraint(equalToConstant: 40),
            
            progressBarFill.topAnchor.constraint(equalTo: progressBarContainer.topAnchor),
            progressBarFill.leadingAnchor.constraint(equalTo: progressBarContainer.leadingAnchor),
            progressBarFill.bottomAnchor.constraint(equalTo: progressBarContainer.bottomAnchor),
            
            progressLabel.centerXAnchor.constraint(equalTo: progressBarContainer.centerXAnchor),
            progressLabel.centerYAnchor.constraint(equalTo: progressBarContainer.centerYAnchor),
            
            habitsStackView.topAnchor.constraint(equalTo: progressBarContainer.bottomAnchor, constant: 30),
            habitsStackView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            habitsStackView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            habitsStackView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -20)
        ])
    }
    
    private func setupActions() {
        totalTrackerButton.addTarget(self, action: #selector(totalTrackerButtonTapped), for: .touchUpInside)
    }
    
    // Helper Methods
    private static func createHabitButton(title: String, taskId: String, isCompleted: Bool, theme: AppTheme) -> UIButton {
        let button = UIButton(type: .system)
        
        // Format title with checkmarks if completed
        let displayTitle = isCompleted ? "✓ \(title) ✓" : title
        button.setTitle(displayTitle, for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 20, weight: .semibold)
        
        // Same background and text color
        button.backgroundColor = theme.primaryButtonColor.withAlphaComponent(0.3)
        button.layer.cornerRadius = 12
        button.setTitleColor(.label, for: .normal)
        
        // Store original title and task ID for later updates
        button.accessibilityIdentifier = title
        button.tag = taskId.hashValue // Store task ID hash in tag
        
        button.heightAnchor.constraint(equalToConstant: 80).isActive = true
        return button
    }
    
    private func checkAuthenticationState() {
        guard Auth.auth().currentUser != nil else {
            showLoginScreen()
            return
        }
        
        // Check if user has valid profile data
        TaskStore.shared.hasValidUserProfile { [weak self] hasValidProfile in
            DispatchQueue.main.async {
                if !hasValidProfile {
                    do {
                        try Auth.auth().signOut()
                        self?.showLoginScreen()
                    } catch {
                        self?.showLoginScreen()
                    }
                }
            }
        }
    }
    
    private func showLoginScreen() {
        let loginVC = LoginViewController()
        navigationController?.setViewControllers([loginVC], animated: false)
    }
    
    private func loadUsername() {
        TaskStore.shared.getUsername { [weak self] username in
            DispatchQueue.main.async {
                if let username = username, !username.isEmpty {
                    self?.navigationItem.title = username
                } else {
                    self?.navigationItem.title = "Habit Tracker"
                }
            }
        }
    }
    
    // Actions
    @objc private func settingsButtonTapped() {
        let settingsVC = SettingsViewController()
        navigationController?.pushViewController(settingsVC, animated: true)
    }
    
    @objc private func totalTrackerButtonTapped() {
        // Navigate to calendar view
        let calendarVC = CalendarViewController()
        navigationController?.pushViewController(calendarVC, animated: true)
    }
    
    @objc private func tasksUpdated() {
        updateCheckmarks()
        reloadHabits()
        loadTotalStreak()
        updateProgressBar()
    }
    
    @objc private func updateCheckmarks() {
        let todayDateID = TaskStore.formatDateID(from: Date())
        let activeTasks = TaskStore.shared.activeTasks()
        
        for button in habitButtons {
            guard let taskId = findTaskIdForButton(button, in: activeTasks),
                  let task = activeTasks.first(where: { $0.id == taskId }) else {
                continue
            }
            
            TaskStore.shared.checkDateResponse(taskId: task.id, dateID: todayDateID) { isCompleted, _ in
                DispatchQueue.main.async {
                    let originalTitle = button.accessibilityIdentifier ?? task.task
                    let displayTitle = isCompleted ? "✓ \(originalTitle) ✓" : originalTitle
                    button.setTitle(displayTitle, for: .normal)
                }
            }
        }
    }
    
    // Find the task ID for a button by matching its stored task ID hash in tag
    private func findTaskIdForButton(_ button: UIButton, in tasks: [TaskItem]) -> String? {
        // First try to find by tag hash (task ID hash)
        let buttonTaskIdHash = button.tag
        if buttonTaskIdHash != 0 {
            if let task = tasks.first(where: { $0.id.hashValue == buttonTaskIdHash }) {
                return task.id
            }
        }
        
        // Fallback: try matching by title
        guard let storedTitle = button.accessibilityIdentifier else { return nil }
        if let task = tasks.first(where: { $0.task == storedTitle }) {
            // Update button tag with correct task ID hash for future lookups
            button.tag = task.id.hashValue
            return task.id
        }
        
        return nil
    }
    
    @objc private func streaksUpdated() {
        loadTotalStreak()
    }
    
    @objc private func allTasksCompleted() {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.enqueuePopup(.allTasksCompleted)
        }
    }
    
    @objc private func randomBonusXP(_ notification: Notification) {
        if let amount = notification.userInfo?["amount"] as? Int {
            enqueuePopup(.randomBonusXP(amount: amount))
        }
    }
    
    @objc private func badgeUnlocked(_ notification: Notification) {
        if let badgeName = notification.userInfo?["badgeName"] as? String,
           let badgeDesc = notification.userInfo?["badgeDesc"] as? String {
            DispatchQueue.main.async { [weak self] in
                self?.enqueuePopup(.badgeUnlocked(name: badgeName, desc: badgeDesc))
            }
        }
    }
    
    // Popup Queue Management
    
    private func enqueuePopup(_ popup: PopupType) {
        popupQueue.append(popup)
        showNextPopupIfNeeded()
    }
    
    private func showNextPopupIfNeeded() {
        guard !isShowingPopup, !popupQueue.isEmpty else { return }
        
        isShowingPopup = true
        let popup = popupQueue.removeFirst()
        
        switch popup {
        case .allTasksCompleted:
            showAllTasksCompletedPopup()
        case .randomBonusXP(let amount):
            showRandomBonusPopup(amount: amount)
        case .badgeUnlocked(let name, let desc):
            showBadgeUnlockedPopup(badgeName: name, badgeDesc: desc)
        }
    }
    
    private func popupDismissed() {
        isShowingPopup = false
        // Show next popup after a brief delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            self?.showNextPopupIfNeeded()
        }
    }
    
    private func showBadgeUnlockedPopup(badgeName: String, badgeDesc: String) {
        let alert = UIAlertController(
            title: "🎉 Badge Unlocked!",
            message: "Congratulations! You've unlocked the '\(badgeName)' badge!\n\n\(badgeDesc)",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Awesome!", style: .default) { [weak self] _ in
            self?.popupDismissed()
        })
        present(alert, animated: true)
    }
    
    private func loadTotalStreak() {
        TaskStore.shared.getTotalStreak { [weak self] streak in
            DispatchQueue.main.async {
                self?.streakLabel.text = "Total Streak: \(streak)"
            }
        }
    }
    
    private func updateCalendarButton() {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, yyyy"
        let dateString = formatter.string(from: Date())
        totalTrackerButton.setTitle(dateString, for: .normal)
    }
    
    private func checkRandomBonusXP() {
        TaskStore.shared.checkRandomBonusXP { [weak self] awarded, amount in
            if awarded, let amount = amount {
                DispatchQueue.main.async {
                    NotificationCenter.default.post(name: .randomBonusXP, object: nil, userInfo: ["amount": amount])
                }
            }
        }
    }
    private func showAllTasksCompletedPopup() {
        let alert = UIAlertController(
            title: "Congratulations! 🎉",
            message: "You have completed all tasks for today and earned 15 bonus XP! Come back tomorrow to continue your streak.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Awesome!", style: .default) { [weak self] _ in
            self?.popupDismissed()
        })
        present(alert, animated: true)
    }
    
    private func showRandomBonusPopup(amount: Int) {
        let alert = UIAlertController(
            title: "Bonus XP! 🎁",
            message: "Congratulations you have earned \(amount) bonus XP for your hard work!",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Thanks!", style: .default) { [weak self] _ in
            self?.popupDismissed()
        })
        present(alert, animated: true)
    }
    
    private func reloadHabits() {
        habitsStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        habitButtons.removeAll()
        
        let active = TaskStore.shared.activeTasks()
        if active.isEmpty {
            let label = UILabel()
            label.text = "No active habits yet. Tap Settings → Customize to pick some."
            label.font = UIFont.systemFont(ofSize: 16)
            label.textColor = .secondaryLabel
            label.numberOfLines = 0
            habitsStackView.addArrangedSubview(label)
            return
        }
        
        let theme = ThemeManager.shared.currentTheme
        let todayDateID = TaskStore.formatDateID(from: Date())
        
        // Use DispatchGroup to wait for all async calls before adding buttons
        let group = DispatchGroup()
        var taskStates: [(task: TaskItem, isCompleted: Bool)] = []
        
        // Check completion status for each task
        for item in active {
            group.enter()
            TaskStore.shared.checkDateResponse(taskId: item.id, dateID: todayDateID) { isCompleted, _ in
                taskStates.append((task: item, isCompleted: isCompleted))
                group.leave()
            }
        }
        
        // Create buttons once checks complete
        group.notify(queue: .main) { [weak self] in
            guard let self = self else { return }
            
            // Clear in case reloadHabits called multiple times
            self.habitsStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
            self.habitButtons.removeAll()
            
            // Create buttons for all tasks (sort by task name)
            let sortedStates = taskStates.sorted { $0.task.task.localizedCaseInsensitiveCompare($1.task.task) == .orderedAscending }
            
            for state in sortedStates {
                let button = ViewController.createHabitButton(title: state.task.task, taskId: state.task.id, isCompleted: state.isCompleted, theme: theme)
                button.addAction(UIAction { [weak self] _ in
                    self?.navigateForTaskName(state.task.task)
                }, for: .touchUpInside)
                self.habitsStackView.addArrangedSubview(button)
                self.habitButtons.append(button)
            }
        }
        updateProgressBar()
    }
    
    private func updateProgressBar() {
        let activeTasks = TaskStore.shared.activeTasks()
        guard !activeTasks.isEmpty else {
            progressLabel.text = "Today's Tasks 0%"
            progressBarWidthConstraint?.isActive = false
            progressBarWidthConstraint = progressBarFill.widthAnchor.constraint(equalTo: progressBarContainer.widthAnchor, multiplier: 0.0)
            progressBarWidthConstraint?.isActive = true
            return
        }
        
        let todayDateID = TaskStore.formatDateID(from: Date())
        var completedCount = 0
        let totalTasks = activeTasks.count
        let group = DispatchGroup()
        
        for task in activeTasks {
            group.enter()
            TaskStore.shared.checkDateResponse(taskId: task.id, dateID: todayDateID) { hasResponse, _ in
                if hasResponse {
                    completedCount += 1
                }
                group.leave()
            }
        }
        
        group.notify(queue: .main) { [weak self] in
            guard let self = self else { return }
            let percentage = totalTasks > 0 ? Int((Double(completedCount) / Double(totalTasks)) * 100) : 0
            self.progressLabel.text = "Today's Tasks \(percentage)%"
            
            self.progressBarWidthConstraint?.isActive = false
            self.progressBarWidthConstraint = self.progressBarFill.widthAnchor.constraint(equalTo: self.progressBarContainer.widthAnchor, multiplier: CGFloat(percentage) / 100.0)
            self.progressBarWidthConstraint?.isActive = true
            
            UIView.animate(withDuration: 0.3) {
                self.view.layoutIfNeeded()
            }
        }
    }
    
    private func navigateForTaskName(_ name: String) {
        if name.localizedCaseInsensitiveContains("journal") {
            let vc = JournalEntryViewController()
            if let journalTask = TaskStore.shared.activeTasks().first(where: { $0.task.localizedCaseInsensitiveContains("journal") }) {
                vc.taskId = journalTask.id
            }
            navigationController?.pushViewController(vc, animated: true)
        } else if name.localizedCaseInsensitiveContains("affirmation") {
            let vc = AffirmationsViewController()
            if let affirmationsTask = TaskStore.shared.activeTasks().first(where: { $0.task.localizedCaseInsensitiveContains("affirmation") }) {
                vc.taskId = affirmationsTask.id
            }
            navigationController?.pushViewController(vc, animated: true)
        } else if name.localizedCaseInsensitiveContains("fact") {
            let vc = FactOfTheDayViewController()
            if let factTask = TaskStore.shared.activeTasks().first(where: { $0.task.localizedCaseInsensitiveContains("fact") }) {
                vc.taskId = factTask.id
            }
            navigationController?.pushViewController(vc, animated: true)
        } else if name.localizedCaseInsensitiveContains("grateful"){
            let vc = GratitudeViewController()
            if let gratitudeTask = TaskStore.shared.activeTasks().first(where: { $0.task.localizedCaseInsensitiveContains("grateful") }) {
                vc.taskId = gratitudeTask.id
            }
            navigationController?.pushViewController(vc, animated: true)
        } else if name.localizedCaseInsensitiveContains("article") {
            let vc = ArticleViewController()
            if let articleTask = TaskStore.shared.activeTasks().first(where: { $0.task.localizedCaseInsensitiveContains("article") }) {
                vc.taskId = articleTask.id
            }
            navigationController?.pushViewController(vc, animated: true)
        } else if name.localizedCaseInsensitiveContains("meditate") {
            let vc = MeditationViewController()
            if let meditationTask = TaskStore.shared.activeTasks().first(where: { $0.task.localizedCaseInsensitiveContains("meditate") }) {
                vc.taskId = meditationTask.id
            }
            navigationController?.pushViewController(vc, animated: true)
        } else if name.localizedCaseInsensitiveContains("yoga") {
            let vc = YogaViewController()
            if let yogaTask = TaskStore.shared.activeTasks().first(where: { $0.task.localizedCaseInsensitiveContains("yoga") }) {
                vc.taskId = yogaTask.id
            }
            navigationController?.pushViewController(vc, animated: true)
        } else if name.localizedCaseInsensitiveContains("song") {
            let vc = SongViewController()
            if let songTask = TaskStore.shared.activeTasks().first(where: { $0.task.localizedCaseInsensitiveContains("song") }) {
                vc.taskId = songTask.id
            }
            navigationController?.pushViewController(vc, animated: true)
        } else if name.localizedCaseInsensitiveContains("exercise") || name.localizedCaseInsensitiveContains("workout") {
            let vc = ExerciseViewController()
            if let exerciseTask = TaskStore.shared.activeTasks().first(where: { $0.task.localizedCaseInsensitiveContains("exercise") || $0.task.localizedCaseInsensitiveContains("workout")}) {
                vc.taskId = exerciseTask.id
            }
            navigationController?.pushViewController(vc, animated: true)
        } else if name.localizedCaseInsensitiveContains("word") {
            let vc = WordPracticeViewController()
            if let wordTask = TaskStore.shared.activeTasks().first(where: { $0.task.localizedCaseInsensitiveContains("word") }) {
                vc.taskId = wordTask.id
            }
            navigationController?.pushViewController(vc, animated: true)
        } else {
            let alert = UIAlertController(
                title: "Error",
                message: "This task does not exist.",
                preferredStyle: .alert
            )
            alert.addAction(UIAlertAction(title: "Ok", style: .default) { [weak self] _ in
                self?.popupDismissed()
            })
            present(alert, animated: true)
        }
    }
}
