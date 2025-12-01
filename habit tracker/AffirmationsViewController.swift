import UIKit

class AffirmationsViewController: UIViewController {
    
    // Properties
    var taskId: String = ""
    var dateID: String? = nil
    
    private var isToday: Bool {
        guard let dateID = dateID else { return true }
        let todayDateID = TaskStore.formatDateID(from: Date())
        return dateID == todayDateID
    }
    
    // UI Elements
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = "Daily Affirmations"
        label.font = UIFont.systemFont(ofSize: 24, weight: .bold)
        label.textColor = .label
        label.textAlignment = .center
        return label
    }()
    
    private let affirmationLabel: UILabel = {
        let label = UILabel()
        label.text = "Loading affirmation..."
        label.font = UIFont.systemFont(ofSize: 20, weight: .medium)
        label.textColor = .label
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()
    
    private let containerView: UIView = {
        let view = UIView()
        view.backgroundColor = .systemGray6
        view.layer.cornerRadius = 12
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
        loadAffirmation()
    }
    
    deinit {
        removeThemeObserver()
    }
    
    // Setup Methods
    private func setupUI() {
        view.backgroundColor = .systemBackground
        title = "Affirmations"
        
        // navigation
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
        containerView.addSubview(affirmationLabel)
        containerView.addSubview(activityIndicator)
    }
    
    private func setupConstraints() {
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        containerView.translatesAutoresizingMaskIntoConstraints = false
        affirmationLabel.translatesAutoresizingMaskIntoConstraints = false
        activityIndicator.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 40),
            titleLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            titleLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            
            containerView.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 40),
            containerView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            containerView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            containerView.heightAnchor.constraint(equalToConstant: 300),
            
            affirmationLabel.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 40),
            affirmationLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 20),
            affirmationLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -20),
            affirmationLabel.bottomAnchor.constraint(lessThanOrEqualTo: containerView.bottomAnchor, constant: -40),
            
            activityIndicator.centerXAnchor.constraint(equalTo: containerView.centerXAnchor),
            activityIndicator.centerYAnchor.constraint(equalTo: containerView.centerYAnchor)
        ])
    }
    
    private func loadAffirmation() {
        let targetDateID = dateID ?? TaskStore.formatDateID(from: Date())
        
        if taskId.isEmpty {
            let affirmationsTask = TaskStore.shared.activeTasks().first { task in
                task.task.localizedCaseInsensitiveContains("affirmation")
            }
            guard let affirmationsId = affirmationsTask?.id else {
                affirmationLabel.text = "Affirmations task not found."
                affirmationLabel.textColor = .secondaryLabel
                return
            }
            taskId = affirmationsId
        }
        
        // Check if affirmation saved
        TaskStore.shared.checkDateResponse(taskId: taskId, dateID: targetDateID) { [weak self] hasResponse, response in
            guard let self = self else { return }
            
            if hasResponse, let savedAffirmation = response, !savedAffirmation.isEmpty {
                // Display saved affirmation
                DispatchQueue.main.async {
                    self.affirmationLabel.text = savedAffirmation
                    self.affirmationLabel.textColor = .label
                    self.activityIndicator.stopAnimating()
                }
            } else if self.isToday {
                // For today, fetch new affirmation and save it
                self.fetchAndSaveAffirmation(dateID: targetDateID)
            } else {
                // For past dates, show message
                DispatchQueue.main.async {
                    self.affirmationLabel.text = "No affirmation for this date."
                    self.affirmationLabel.textColor = .secondaryLabel
                    self.activityIndicator.stopAnimating()
                }
            }
        }
    }
    
    private func fetchAndSaveAffirmation(dateID: String) {
        activityIndicator.startAnimating()
        affirmationLabel.text = "Loading affirmation..."
        
        TaskStore.shared.fetchAffirmation { [weak self] result in
            guard let self = self else { return }
            
            DispatchQueue.main.async {
                self.activityIndicator.stopAnimating()
                
                switch result {
                case .success(let affirmation):
                    self.affirmationLabel.text = affirmation
                    self.affirmationLabel.textColor = .label
                    
                    // Automatically save the affirmation
                    TaskStore.shared.saveDateResponse(taskId: self.taskId, dateID: dateID, response: affirmation) { error in
                    }
                    
                case .failure(_):
                    self.affirmationLabel.text = "Failed to load affirmation. Please try again."
                    self.affirmationLabel.textColor = .systemRed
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

