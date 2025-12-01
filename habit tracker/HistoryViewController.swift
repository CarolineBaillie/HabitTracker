import UIKit

class HistoryViewController: UIViewController {
    
    // UI Elements
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = "Select task to view history"
        label.font = UIFont.systemFont(ofSize: 20, weight: .bold)
        label.textColor = .label
        label.textAlignment = .center
        return label
    }()
    
    private var taskButtons: [String: UIButton] = [:]
    
    private let stackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 16
        stackView.distribution = .fillEqually
        return stackView
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupConstraints()
        setupThemeSupport()
        loadTasks()
        NotificationCenter.default.addObserver(self, selector: #selector(tasksUpdated), name: .tasksUpdated, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(streaksUpdated), name: .streaksUpdated, object: nil)
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
        removeThemeObserver()
    }
    
    override func applyThemeToSubviews() {
        super.applyThemeToSubviews()
        let theme = ThemeManager.shared.currentTheme
        
        for (_, button) in taskButtons {
            button.backgroundColor = theme.primaryButtonColor.withAlphaComponent(0.3)
        }
    }
    
    // Setup Methods
    private func setupUI() {
        view.backgroundColor = .systemBackground
        title = "History"
        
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
        view.addSubview(stackView)
    }
    
    private func setupConstraints() {
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        stackView.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 40),
            titleLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            titleLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            
            stackView.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 40),
            stackView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            stackView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            stackView.bottomAnchor.constraint(lessThanOrEqualTo: view.bottomAnchor, constant: -20)
        ])
    }
    
    @objc private func tasksUpdated() {
        loadTasks()
    }
    
    @objc private func streaksUpdated() {
        updateStreaks()
    }
    
    private func loadTasks() {
        stackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        taskButtons.removeAll()
        
        let activeTasks = TaskStore.shared.activeTasks()
        guard !activeTasks.isEmpty else {
            let label = UILabel()
            label.text = "No active tasks to view history."
            label.font = UIFont.systemFont(ofSize: 16)
            label.textColor = .secondaryLabel
            label.textAlignment = .center
            stackView.addArrangedSubview(label)
            return
        }
        
        for task in activeTasks {
            let button = createTaskButton(title: task.task, taskId: task.id)
            button.heightAnchor.constraint(equalToConstant: 60).isActive = true
            taskButtons[task.id] = button
            
            button.addAction(UIAction { [weak self] _ in
                let historyDatesVC = HistoryDatesViewController()
                historyDatesVC.taskId = task.id
                historyDatesVC.taskName = task.task
                self?.navigationController?.pushViewController(historyDatesVC, animated: true)
            }, for: .touchUpInside)
            
            stackView.addArrangedSubview(button)
            
            loadStreakForTask(taskId: task.id, button: button)
        }
    }
    
    private func loadStreakForTask(taskId: String, button: UIButton) {
        TaskStore.shared.getTaskStreak(taskId: taskId) { [weak self] streak in
            DispatchQueue.main.async {
                self?.updateButtonWithStreak(button: button, streak: streak)
            }
        }
    }
    
    private func updateStreaks() {
        for (taskId, button) in taskButtons {
            loadStreakForTask(taskId: taskId, button: button)
        }
    }
    
    // Helper Methods
    private func createTaskButton(title: String, taskId: String) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 18, weight: .medium)
        button.setTitleColor(.label, for: .normal)
        let theme = ThemeManager.shared.currentTheme
        button.backgroundColor = theme.primaryButtonColor.withAlphaComponent(0.3)
        button.layer.cornerRadius = 12
        button.contentHorizontalAlignment = .left
        button.titleEdgeInsets = UIEdgeInsets(top: 0, left: 20, bottom: 0, right: 0)
        
        // Add streak label (update)
        let streakLabel = UILabel()
        streakLabel.tag = 999 // Tag to find it later
        streakLabel.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
        streakLabel.textColor = .systemBlue
        streakLabel.text = "Loading..."
        streakLabel.translatesAutoresizingMaskIntoConstraints = false
        button.addSubview(streakLabel)
        
        NSLayoutConstraint.activate([
            streakLabel.trailingAnchor.constraint(equalTo: button.trailingAnchor, constant: -20),
            streakLabel.centerYAnchor.constraint(equalTo: button.centerYAnchor)
        ])
        
        return button
    }
    
    private func updateButtonWithStreak(button: UIButton, streak: Int) {
        if let streakLabel = button.subviews.first(where: { $0.tag == 999 }) as? UILabel {
            streakLabel.text = "\(streak) day\(streak == 1 ? "" : "s") streak"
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
