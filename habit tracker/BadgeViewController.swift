import UIKit

class BadgeViewController: UIViewController {
    
    // UI Elements
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = "Badges"
        label.font = UIFont.systemFont(ofSize: 28, weight: .bold)
        label.textColor = .label
        label.textAlignment = .center
        return label
    }()
    
    private let collectionView: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .vertical
        layout.minimumInteritemSpacing = 20
        layout.minimumLineSpacing = 30
        layout.sectionInset = UIEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)
        
        let collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.backgroundColor = .systemBackground
        collectionView.showsVerticalScrollIndicator = true
        return collectionView
    }()
    
    private let emptyStateLabel: UILabel = {
        let label = UILabel()
        label.text = "No badges unlocked yet.\nKeep completing habits to earn badges!"
        label.font = UIFont.systemFont(ofSize: 16, weight: .medium)
        label.textColor = .secondaryLabel
        label.textAlignment = .center
        label.numberOfLines = 0
        label.isHidden = true
        return label
    }()
    
    private let activityIndicator: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .large)
        indicator.hidesWhenStopped = true
        return indicator
    }()
    
    private var badges: [BadgeItem] = []
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupConstraints()
        setupThemeSupport()
        loadBadges()
    }
    
    deinit {
        removeThemeObserver()
    }
    
    // Setup Methods
    private func setupUI() {
        view.backgroundColor = .systemBackground
        title = "Badges"
        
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
        
        collectionView.delegate = self
        collectionView.dataSource = self
        collectionView.register(BadgeCollectionViewCell.self, forCellWithReuseIdentifier: "BadgeCell")
        
        view.addSubview(titleLabel)
        view.addSubview(collectionView)
        view.addSubview(emptyStateLabel)
        view.addSubview(activityIndicator)
    }
    
    private func setupConstraints() {
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        emptyStateLabel.translatesAutoresizingMaskIntoConstraints = false
        activityIndicator.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20),
            titleLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            titleLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            
            collectionView.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 20),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            
            emptyStateLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emptyStateLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            emptyStateLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 40),
            emptyStateLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -40),
            
            activityIndicator.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            activityIndicator.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
    }
    
    private func loadBadges() {
        activityIndicator.startAnimating()
        emptyStateLabel.isHidden = true
        
        TaskStore.shared.fetchUnlockedBadges { [weak self] badges in
            DispatchQueue.main.async {
                self?.activityIndicator.stopAnimating()
                self?.badges = badges
                self?.collectionView.reloadData()
                
                if badges.isEmpty {
                    self?.emptyStateLabel.isHidden = false
                } else {
                    self?.emptyStateLabel.isHidden = true
                }
            }
        }
    }
    
    private func showBadgeDescription(badge: BadgeItem) {
        let alert = UIAlertController(
            title: badge.badge,
            message: badge.desc,
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        
        present(alert, animated: true)
    }
    
    // Actions
    @objc private func backButtonTapped() {
        navigationController?.popViewController(animated: true)
    }
    
    @objc private func homeButtonTapped() {
        navigationController?.popToRootViewController(animated: true)
    }
}

extension BadgeViewController: UICollectionViewDataSource {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return badges.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "BadgeCell", for: indexPath) as! BadgeCollectionViewCell
        let badge = badges[indexPath.item]
        cell.configure(with: badge)
        return cell
    }
}

extension BadgeViewController: UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
        let badge = badges[indexPath.item]
        showBadgeDescription(badge: badge)
    }
}

extension BadgeViewController: UICollectionViewDelegateFlowLayout {
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        let padding: CGFloat = 40
        let spacing: CGFloat = 20
        let itemsPerRow: CGFloat = 2
        let availableWidth = collectionView.bounds.width - padding - spacing
        let itemWidth = availableWidth / itemsPerRow
        let itemHeight = itemWidth + 40
        
        return CGSize(width: itemWidth, height: itemHeight)
    }
}

class BadgeCollectionViewCell: UICollectionViewCell {
    private let badgeImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        imageView.clipsToBounds = true
        imageView.layer.cornerRadius = 12
        let theme = ThemeManager.shared.currentTheme
        imageView.backgroundColor = theme.primaryButtonColor.withAlphaComponent(0.3)
        return imageView
    }()
    
    private let badgeNameLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        label.textColor = .label
        label.textAlignment = .center
        label.numberOfLines = 2
        return label
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupUI() {
        contentView.addSubview(badgeImageView)
        contentView.addSubview(badgeNameLabel)
        
        badgeImageView.translatesAutoresizingMaskIntoConstraints = false
        badgeNameLabel.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            badgeImageView.topAnchor.constraint(equalTo: contentView.topAnchor),
            badgeImageView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            badgeImageView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            badgeImageView.heightAnchor.constraint(equalTo: badgeImageView.widthAnchor),
            
            badgeNameLabel.topAnchor.constraint(equalTo: badgeImageView.bottomAnchor, constant: 8),
            badgeNameLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 4),
            badgeNameLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -4),
            badgeNameLabel.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor)
        ])
    }
    
    func configure(with badge: BadgeItem) {
        badgeNameLabel.text = badge.badge
        
        // Color
        let theme = ThemeManager.shared.currentTheme
        badgeImageView.backgroundColor = theme.primaryButtonColor.withAlphaComponent(0.3)
        
        // Image
        var image: UIImage? = UIImage(named: badge.image)
        if image == nil {
            let nameWithoutExt = (badge.image as NSString).deletingPathExtension
            image = UIImage(named: nameWithoutExt)
        }
        if image == nil {
            let nameWithPNG = badge.image.hasSuffix(".png") ? badge.image : "\(badge.image).png"
            image = UIImage(named: nameWithPNG)
        }
        if let loadedImage = image {
            badgeImageView.image = loadedImage
            badgeImageView.tintColor = nil
        } else {
            // Placeholder image if not found
            badgeImageView.image = UIImage(systemName: "star.fill")
            badgeImageView.tintColor = .systemYellow
        }
    }
}

