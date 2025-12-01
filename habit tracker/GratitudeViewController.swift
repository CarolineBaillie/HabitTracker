import UIKit

class GratitudeViewController: UIViewController {
    
    // Properties
    var taskId: String = ""
    var dateID: String? = nil
    
    private var isToday: Bool {
        guard let dateID = dateID else { return true }
        let todayDateID = TaskStore.formatDateID(from: Date())
        return dateID == todayDateID
    }
    
    // UI Elements
    private let scrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.showsVerticalScrollIndicator = true
        return scrollView
    }()
    
    private let contentView = UIView()
    
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = "One Thing You Are Grateful For"
        label.font = UIFont.systemFont(ofSize: 24, weight: .bold)
        label.textColor = .label
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()
    
    private let textView: UITextView = {
        let textView = UITextView()
        textView.font = UIFont.systemFont(ofSize: 16)
        textView.layer.cornerRadius = 12
        textView.text = "Write one thing you are grateful for..."
        textView.textColor = .placeholderText
        textView.backgroundColor = .systemGray6
        return textView
    }()
    
    private let saveButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Save Entry", for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 18, weight: .semibold)
        button.backgroundColor = .clear
        button.setTitleColor(.label, for: .normal)
        button.layer.cornerRadius = 8
        button.layer.borderWidth = 1
        button.layer.borderColor = UIColor.label.cgColor
        return button
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupConstraints()
        setupActions()
        setupThemeSupport()
        loadResponse()
    }
    
    deinit {
        removeThemeObserver()
    }
    
    // Setup Methods
    private func setupUI() {
        view.backgroundColor = .systemBackground
        title = "Gratitude"
        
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
        contentView.addSubview(textView)
        contentView.addSubview(saveButton)
        
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tapGesture.cancelsTouchesInView = false
        view.addGestureRecognizer(tapGesture)
    }
    
    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }
    
    private func setupConstraints() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        contentView.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        textView.translatesAutoresizingMaskIntoConstraints = false
        saveButton.translatesAutoresizingMaskIntoConstraints = false
        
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
            
            textView.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 30),
            textView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            textView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            textView.heightAnchor.constraint(equalToConstant: 300),
            
            saveButton.topAnchor.constraint(equalTo: textView.bottomAnchor, constant: 30),
            saveButton.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            saveButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            saveButton.heightAnchor.constraint(equalToConstant: 50),
            saveButton.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -20)
        ])
    }
    
    private func setupActions() {
        saveButton.addTarget(self, action: #selector(saveButtonTapped), for: .touchUpInside)
        textView.delegate = self
        
        configureForToday()
    }
    
    private func configureForToday() {
        if isToday {
            textView.isEditable = true
            saveButton.isHidden = false
            saveButton.isEnabled = true
        } else {
            textView.isEditable = false
            saveButton.isHidden = true
        }
    }
    
    private func loadResponse() {
        let targetDateID = dateID ?? TaskStore.formatDateID(from: Date())
        
        if taskId.isEmpty {
            let gratitudeTask = TaskStore.shared.activeTasks().first { task in
                task.task.localizedCaseInsensitiveContains("grateful") || task.task.localizedCaseInsensitiveContains("gratitude")
            }
            guard let gratitudeId = gratitudeTask?.id else {
                return
            }
            taskId = gratitudeId
        }
        
        TaskStore.shared.checkDateResponse(taskId: taskId, dateID: targetDateID) { [weak self] hasResponse, response in
            DispatchQueue.main.async {
                guard let self = self else { return }
                if hasResponse, let response = response, !response.isEmpty {
                    self.textView.text = response
                    self.textView.textColor = .label
                } else {
                    if self.isToday {
                        self.textView.text = ""
                        self.textView.textColor = .label
                    } else {
                        self.textView.text = "No entry for this date."
                        self.textView.textColor = .secondaryLabel
                    }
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
    
    @objc private func saveButtonTapped() {
        guard isToday else {
            return
        }
        
        let entryText = textView.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !entryText.isEmpty else {
            showAlert(title: "Empty Entry", message: "Please write something before saving.")
            return
        }
        
        let todayDateID = TaskStore.formatDateID(from: Date())
        
        var targetTaskId = taskId
        if targetTaskId.isEmpty {
            let gratitudeTask = TaskStore.shared.activeTasks().first { task in
                task.task.localizedCaseInsensitiveContains("grateful") || task.task.localizedCaseInsensitiveContains("gratitude")
            }
            guard let gratitudeId = gratitudeTask?.id else {
                showAlert(title: "Error", message: "Gratitude task not found.")
                return
            }
            targetTaskId = gratitudeId
        }
        
        // Check if this entry already exists
        saveButton.isEnabled = false
        saveButton.setTitle("Checking...", for: .normal)
        
        TaskStore.shared.checkIfGratitudeEntryExists(taskId: targetTaskId, entryText: entryText) { [weak self] exists in
            guard let self = self else { return }
            
            DispatchQueue.main.async {
                self.saveButton.isEnabled = true
                self.saveButton.setTitle("Save Entry", for: .normal)
                
                if exists {
                    self.showAlert(title: "Duplicate Entry", message: "This entry already exists. Please write something different.")
                    return
                }
                
                // Save to Firestore
                self.saveButton.isEnabled = false
                self.saveButton.setTitle("Saving...", for: .normal)
                
                TaskStore.shared.saveDateResponse(taskId: targetTaskId, dateID: todayDateID, response: entryText) { error in
                    DispatchQueue.main.async {
                        self.saveButton.isEnabled = true
                        self.saveButton.setTitle("Save Entry", for: .normal)
                        
                        if let error = error {
                            self.showAlert(title: "Save Failed", message: error.localizedDescription)
                        } else {
                            self.showAlert(title: "Entry Saved", message: "Your gratitude entry has been saved successfully.")
                        }
                    }
                }
            }
        }
    }
    
    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}

extension GratitudeViewController: UITextViewDelegate {
    func textViewDidBeginEditing(_ textView: UITextView) {
        if textView.textColor == .placeholderText {
            textView.text = ""
            textView.textColor = .label
        }
    }
    
    func textViewDidEndEditing(_ textView: UITextView) {
        if textView.text.isEmpty {
            textView.text = "Write one thing you are grateful for..."
            textView.textColor = .placeholderText
        }
    }
}
