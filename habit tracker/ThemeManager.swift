import UIKit

struct AppTheme {
    let key: String
    let backgroundColor: UIColor
    let primaryButtonColor: UIColor
    let primaryTextColor: UIColor
}

class ThemeManager {
    static let shared = ThemeManager()
    
    private init() {}
    
    private let themes: [String: AppTheme] = [
        "default": AppTheme(
            key: "default",
            backgroundColor: .systemBackground,
            primaryButtonColor: .systemBlue,
            primaryTextColor: .label
        ),
        "ocean": AppTheme(
            key: "ocean",
            backgroundColor: UIColor(red: 0.88, green: 0.95, blue: 1.0, alpha: 1.0),
            primaryButtonColor: UIColor.systemTeal,
            primaryTextColor: .label
        ),
        "sunset": AppTheme(
            key: "sunset",
            backgroundColor: UIColor(red: 1.0, green: 0.93, blue: 0.88, alpha: 1.0),
            primaryButtonColor: UIColor.systemOrange,
            primaryTextColor: .label
        ),
        "forest": AppTheme(
            key: "forest",
            backgroundColor: UIColor(red: 0.90, green: 0.96, blue: 0.90, alpha: 1.0),
            primaryButtonColor: UIColor.systemGreen,
            primaryTextColor: .label
        )
    ]
    
    private(set) var currentThemeKey: String = "default"
    
    var currentTheme: AppTheme {
        themes[currentThemeKey] ?? themes["default"]!
    }
    
    func setTheme(key: String) {
        if themes[key] != nil {
            currentThemeKey = key
        } else {
            currentThemeKey = "default"
        }
        NotificationCenter.default.post(name: .themeChanged, object: nil, userInfo: ["themeKey": currentThemeKey])
    }
    
    func applyBackground(to view: UIView) {
        view.backgroundColor = currentTheme.backgroundColor
    }
    
    // Apply theme to a view controller's main view and common UI elements
    func applyTheme(to viewController: UIViewController) {
        let theme = currentTheme
        
        viewController.view.backgroundColor = theme.backgroundColor
        
        // Navigation bar
        if let navBar = viewController.navigationController?.navigationBar {
            navBar.barTintColor = theme.backgroundColor
            navBar.backgroundColor = theme.backgroundColor
            if currentThemeKey == "default" {
                navBar.barTintColor = .white
                navBar.backgroundColor = .white
            }
            navBar.isTranslucent = true
            navBar.setBackgroundImage(UIImage(), for: .default)
            navBar.shadowImage = UIImage() // Remove shadow line
            navBar.standardAppearance.configureWithTransparentBackground()
            navBar.scrollEdgeAppearance?.configureWithTransparentBackground()
            navBar.compactAppearance?.configureWithTransparentBackground()
            navBar.layer.shadowColor = UIColor.clear.cgColor
            navBar.layer.shadowOpacity = 0
            navBar.layer.shadowOffset = .zero
            navBar.layer.shadowRadius = 0
        }
        
        viewController.view.subviews.forEach { subview in
            if let scrollView = subview as? UIScrollView {
                scrollView.backgroundColor = theme.backgroundColor
            }
        }
    }
}

extension UIViewController {
    func setupThemeSupport() {
        // Apply theme initially
        ThemeManager.shared.applyTheme(to: self)
        
        // Listen for theme changes
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(themeDidChange),
            name: .themeChanged,
            object: nil
        )
    }
    
    func removeThemeObserver() {
        NotificationCenter.default.removeObserver(self, name: .themeChanged, object: nil)
    }
    
    @objc private func themeDidChange() {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            ThemeManager.shared.applyTheme(to: self)
            self.applyThemeToSubviews()
        }
    }
    
    @objc func applyThemeToSubviews() {
        let theme = ThemeManager.shared.currentTheme
        applyThemeToButtons(in: view, theme: theme)
        applyThemeToCollectionViews(in: view, theme: theme)
    }
    
    private func applyThemeToButtons(in view: UIView, theme: AppTheme) {
        for subview in view.subviews {
            if let button = subview as? UIButton {
                // If button has systemBlue background, apply theme color
                if button.backgroundColor == .systemBlue || 
                   button.backgroundColor?.cgColor == UIColor.systemBlue.cgColor {
                    button.backgroundColor = theme.primaryButtonColor
                }
            }
            applyThemeToButtons(in: subview, theme: theme)
        }
    }
    
    private func applyThemeToCollectionViews(in view: UIView, theme: AppTheme) {
        for subview in view.subviews {
            if let collectionView = subview as? UICollectionView {
                collectionView.backgroundColor = theme.backgroundColor
            }
            applyThemeToCollectionViews(in: subview, theme: theme)
        }
    }
}


