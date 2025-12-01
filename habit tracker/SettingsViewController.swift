import UIKit
import FirebaseAuth

class SettingsViewController: UIViewController {
    
    // UI Elements
    private lazy var customizeButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Customize", for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 18, weight: .medium)
        button.setTitleColor(.label, for: .normal)
        let theme = ThemeManager.shared.currentTheme
        button.backgroundColor = theme.primaryButtonColor.withAlphaComponent(0.3)
        button.layer.cornerRadius = 12
        button.contentHorizontalAlignment = .left
        button.titleEdgeInsets = UIEdgeInsets(top: 0, left: 20, bottom: 0, right: 0)
        return button
    }()
    
    private lazy var historyButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("History", for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 18, weight: .medium)
        button.setTitleColor(.label, for: .normal)
        let theme = ThemeManager.shared.currentTheme
        button.backgroundColor = theme.primaryButtonColor.withAlphaComponent(0.3)
        button.layer.cornerRadius = 12
        button.contentHorizontalAlignment = .left
        button.titleEdgeInsets = UIEdgeInsets(top: 0, left: 20, bottom: 0, right: 0)
        return button
    }()
    
    private lazy var badgesButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Badges", for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 18, weight: .medium)
        button.setTitleColor(.label, for: .normal)
        let theme = ThemeManager.shared.currentTheme
        button.backgroundColor = theme.primaryButtonColor.withAlphaComponent(0.3)
        button.layer.cornerRadius = 12
        button.contentHorizontalAlignment = .left
        button.titleEdgeInsets = UIEdgeInsets(top: 0, left: 20, bottom: 0, right: 0)
        return button
    }()
    
    private lazy var rewardsButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Rewards", for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 18, weight: .medium)
        button.setTitleColor(.label, for: .normal)
        let theme = ThemeManager.shared.currentTheme
        button.backgroundColor = theme.primaryButtonColor.withAlphaComponent(0.3)
        button.layer.cornerRadius = 12
        button.contentHorizontalAlignment = .left
        button.titleEdgeInsets = UIEdgeInsets(top: 0, left: 20, bottom: 0, right: 0)
        return button
    }()
    
    private lazy var logoutButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Logout", for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 18, weight: .medium)
        button.setTitleColor(.systemRed, for: .normal)
        let theme = ThemeManager.shared.currentTheme
        button.backgroundColor = theme.primaryButtonColor.withAlphaComponent(0.3)
        button.layer.cornerRadius = 12
        button.contentHorizontalAlignment = .left
        button.titleEdgeInsets = UIEdgeInsets(top: 0, left: 20, bottom: 0, right: 0)
        return button
    }()
    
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
        setupActions()
        setupThemeSupport()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        applyThemeToSubviews()
    }
    
    deinit {
        removeThemeObserver()
    }
    
    override func applyThemeToSubviews() {
        super.applyThemeToSubviews()
        let theme = ThemeManager.shared.currentTheme
        
        // Apply theme colors to all buttons
        customizeButton.backgroundColor = theme.primaryButtonColor.withAlphaComponent(0.3)
        historyButton.backgroundColor = theme.primaryButtonColor.withAlphaComponent(0.3)
        badgesButton.backgroundColor = theme.primaryButtonColor.withAlphaComponent(0.3)
        rewardsButton.backgroundColor = theme.primaryButtonColor.withAlphaComponent(0.3)
        // Logout button keeps red text but gets themed background
        logoutButton.backgroundColor = theme.primaryButtonColor.withAlphaComponent(0.3)
    }
    
    // Setup Methods
    private func setupUI() {
        view.backgroundColor = .systemBackground
        title = "Settings"
        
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
        
        view.addSubview(stackView)
        [customizeButton, historyButton, badgesButton, rewardsButton, logoutButton].forEach {
            stackView.addArrangedSubview($0)
        }
    }
    
    private func setupConstraints() {
        stackView.translatesAutoresizingMaskIntoConstraints = false
        customizeButton.translatesAutoresizingMaskIntoConstraints = false
        historyButton.translatesAutoresizingMaskIntoConstraints = false
        badgesButton.translatesAutoresizingMaskIntoConstraints = false
        rewardsButton.translatesAutoresizingMaskIntoConstraints = false
        logoutButton.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            stackView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 40),
            stackView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            stackView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            
            customizeButton.heightAnchor.constraint(equalToConstant: 60),
            historyButton.heightAnchor.constraint(equalToConstant: 60),
            badgesButton.heightAnchor.constraint(equalToConstant: 60),
            rewardsButton.heightAnchor.constraint(equalToConstant: 60),
            logoutButton.heightAnchor.constraint(equalToConstant: 60)
        ])
    }
    
    private func setupActions() {
        customizeButton.addTarget(self, action: #selector(customizeButtonTapped), for: .touchUpInside)
        historyButton.addTarget(self, action: #selector(historyButtonTapped), for: .touchUpInside)
        badgesButton.addTarget(self, action: #selector(badgesButtonTapped), for: .touchUpInside)
        rewardsButton.addTarget(self, action: #selector(rewardsButtonTapped), for: .touchUpInside)
        logoutButton.addTarget(self, action: #selector(logoutButtonTapped), for: .touchUpInside)
    }
    
    // Actions
    @objc private func backButtonTapped() {
        navigationController?.popViewController(animated: true)
    }
    
    @objc private func homeButtonTapped() {
        navigationController?.popToRootViewController(animated: true)
    }
    
    @objc private func customizeButtonTapped() {
        let customizeVC = CustomizeViewController()
        navigationController?.pushViewController(customizeVC, animated: true)
    }
    
    @objc private func historyButtonTapped() {
        let historyVC = HistoryViewController()
        navigationController?.pushViewController(historyVC, animated: true)
    }
    
    @objc private func badgesButtonTapped() {
        let badgesVC = BadgeViewController()
        navigationController?.pushViewController(badgesVC, animated: true)
    }
    
    @objc private func rewardsButtonTapped() {
        let rewardsVC = RewardsViewController()
        navigationController?.pushViewController(rewardsVC, animated: true)
    }
    
    @objc private func logoutButtonTapped() {
        AuthenticationManager.shared.signOut { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success:
                    // After logout show login screen
                    let login = LoginViewController()
                    self?.navigationController?.setViewControllers([login], animated: true)
                case .failure(let error):
                    let alert = UIAlertController(title: "Logout Failed", message: error.localizedDescription, preferredStyle: .alert)
                    alert.addAction(UIAlertAction(title: "OK", style: .default))
                    self?.present(alert, animated: true)
                }
            }
        }
    }
}
