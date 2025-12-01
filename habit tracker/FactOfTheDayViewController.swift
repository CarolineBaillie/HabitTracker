import UIKit

class FactOfTheDayViewController: UIViewController {
    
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
        label.text = "Fact of the Day"
        label.font = UIFont.systemFont(ofSize: 24, weight: .bold)
        label.textColor = .label
        label.textAlignment = .center
        return label
    }()
    
    private let factLabel: UILabel = {
        let label = UILabel()
        label.text = "Loading fact..."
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
        loadFact()
    }
    
    deinit {
        removeThemeObserver()
    }
    
    // Setup Methods
    private func setupUI() {
        view.backgroundColor = .systemBackground
        title = "Fact of the Day"
        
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
        containerView.addSubview(factLabel)
        containerView.addSubview(activityIndicator)
    }
    
    private func setupConstraints() {
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        containerView.translatesAutoresizingMaskIntoConstraints = false
        factLabel.translatesAutoresizingMaskIntoConstraints = false
        activityIndicator.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 40),
            titleLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            titleLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            
            containerView.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 40),
            containerView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            containerView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            containerView.heightAnchor.constraint(equalToConstant: 300),
            
            factLabel.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 40),
            factLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 20),
            factLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -20),
            factLabel.bottomAnchor.constraint(lessThanOrEqualTo: containerView.bottomAnchor, constant: -40),
            
            activityIndicator.centerXAnchor.constraint(equalTo: containerView.centerXAnchor),
            activityIndicator.centerYAnchor.constraint(equalTo: containerView.centerYAnchor)
        ])
    }
    
    private func loadFact() {
        let targetDateID = dateID ?? TaskStore.formatDateID(from: Date())
        
        if taskId.isEmpty {
            let factTask = TaskStore.shared.activeTasks().first { task in
                task.task.localizedCaseInsensitiveContains("fact")
            }
            guard let factId = factTask?.id else {
                factLabel.text = "Fact of the day task not found."
                factLabel.textColor = .secondaryLabel
                return
            }
            taskId = factId
        }
        
        // Fact saved already
        TaskStore.shared.checkDateResponse(taskId: taskId, dateID: targetDateID) { [weak self] hasResponse, response in
            guard let self = self else { return }
            
            if hasResponse, let savedFact = response, !savedFact.isEmpty {
                DispatchQueue.main.async {
                    self.factLabel.text = savedFact
                    self.factLabel.textColor = .label
                    self.activityIndicator.stopAnimating()
                }
            } else if self.isToday {
                // Fetch and display fact
                self.fetchAndSaveFact(dateID: targetDateID)
            } else {
                // For past dates
                DispatchQueue.main.async {
                    self.factLabel.text = "No fact for this date."
                    self.factLabel.textColor = .secondaryLabel
                    self.activityIndicator.stopAnimating()
                }
            }
        }
    }
    
    private func fetchAndSaveFact(dateID: String) {
        activityIndicator.startAnimating()
        factLabel.text = "Loading fact..."
        
        TaskStore.shared.fetchFact { [weak self] result in
            guard let self = self else { return }
            
            DispatchQueue.main.async {
                self.activityIndicator.stopAnimating()
                
                switch result {
                case .success(let fact):
                    self.factLabel.text = fact
                    self.factLabel.textColor = .label
                    
                    TaskStore.shared.saveDateResponse(taskId: self.taskId, dateID: dateID, response: fact) { error in
                    }
                    
                case .failure(_):
                    self.factLabel.text = "Failed to load fact. Please try again."
                    self.factLabel.textColor = .systemRed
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

