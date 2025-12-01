import UIKit
import FirebaseAuth

class CustomizeViewController: UIViewController {
    
    // UI Elements
    private let scrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.showsVerticalScrollIndicator = true
        return scrollView
    }()
    
    private let contentView = UIView()
    
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = "Select All Preferred Habits"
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
        stackView.distribution = .fill
        return stackView
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupConstraints()
        setupActions()
        setupThemeSupport()
        checkIfAllTasksCompleted()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        checkIfAllTasksCompleted()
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
        title = "Customize"
        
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
        
        contentView.addSubview(titleLabel)
        contentView.addSubview(stackView)
        
        reloadTasks()
        NotificationCenter.default.addObserver(self, selector: #selector(tasksUpdated), name: .tasksUpdated, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(allTasksCompleted), name: .allTasksCompleted, object: nil)
    }
    
    private func setupConstraints() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        contentView.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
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
            
            titleLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 40),
            titleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            titleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            
            stackView.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 40),
            stackView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            stackView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            stackView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -20)
        ])
    }
    
    private func setupActions() {}
    
    // Helper Methods
    private static func createTaskButton(title: String, isSelected: Bool) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 20, weight: .semibold)
        button.setTitleColor(.label, for: .normal)
        let theme = ThemeManager.shared.currentTheme
        button.backgroundColor = theme.primaryButtonColor.withAlphaComponent(0.3)
        button.layer.cornerRadius = 12
        button.contentHorizontalAlignment = .left
        button.titleEdgeInsets = UIEdgeInsets(top: 0, left: 20, bottom: 0, right: 0)
        
        let toggleSwitch = UISwitch()
        toggleSwitch.isOn = isSelected
        toggleSwitch.translatesAutoresizingMaskIntoConstraints = false
        button.addSubview(toggleSwitch)
        
        NSLayoutConstraint.activate([
            toggleSwitch.trailingAnchor.constraint(equalTo: button.trailingAnchor, constant: -20),
            toggleSwitch.centerYAnchor.constraint(equalTo: button.centerYAnchor)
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
    
    @objc private func tasksUpdated() {
        reloadTasks()
    }
    
    @objc private func allTasksCompleted() {
        checkIfAllTasksCompleted()
    }
    
    private func reloadTasks() {
        stackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        taskButtons.removeAll()
        
        let tasks = TaskStore.shared.allTasks
        for task in tasks {
            let button = CustomizeViewController.createTaskButton(title: task.task, isSelected: task.isActive)
            button.heightAnchor.constraint(equalToConstant: 80).isActive = true
            taskButtons[task.id] = button
            // Toggle switch tap
            if let toggle = button.subviews.compactMap({ $0 as? UISwitch }).first {
                toggle.isOn = task.isActive
                toggle.addAction(UIAction { _ in
                    TaskStore.shared.setTaskActive(taskId: task.id, isActive: toggle.isOn)
                }, for: .valueChanged)
            }
            // Whole row tap toggles too
            button.addAction(UIAction { _ in
                let newValue: Bool
                if let toggle = button.subviews.compactMap({ $0 as? UISwitch }).first {
                    newValue = !toggle.isOn
                    toggle.setOn(newValue, animated: true)
                } else {
                    newValue = !(task.isActive)
                }
                TaskStore.shared.setTaskActive(taskId: task.id, isActive: newValue)
            }, for: .touchUpInside)
            stackView.addArrangedSubview(button)
        }
        
        // Check if all tasks completed (disable if needed)
        checkIfAllTasksCompleted()
    }
    
    private func checkIfAllTasksCompleted() {
        TaskStore.shared.checkAllTasksCompleted { [weak self] allCompleted in
            guard let self = self else { return }
            
            // Disable all buttons if all tasks are completed for today
            for (_, button) in self.taskButtons {
                button.isEnabled = !allCompleted
                button.alpha = allCompleted ? 0.5 : 1.0
                
                // Disable toggle switches
                if let toggle = button.subviews.compactMap({ $0 as? UISwitch }).first {
                    toggle.isEnabled = !allCompleted
                }
            }
            
            // Update title
            if allCompleted {
                self.titleLabel.text = "All Tasks Completed Today - Customization Disabled"
            } else {
                self.titleLabel.text = "Select All Preferred Habits"
            }
        }
    }
}
