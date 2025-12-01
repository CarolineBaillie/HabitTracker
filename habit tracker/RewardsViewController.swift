import UIKit

class RewardsViewController: UIViewController {
    
    private enum Segment: Int {
        case shop = 0
        case myItems = 1
    }
    
    // UI Elements
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = "Rewards"
        label.font = UIFont.systemFont(ofSize: 28, weight: .bold)
        label.textColor = .label
        label.textAlignment = .center
        return label
    }()
    
    private let xpLabel: UILabel = {
        let label = UILabel()
        label.text = "XP: 0"
        label.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
        label.textAlignment = .center
        return label
    }()
    
    private let segmentedControl: UISegmentedControl = {
        let control = UISegmentedControl(items: ["Shop", "My Items"])
        control.selectedSegmentIndex = 0
        return control
    }()
    
    private let collectionView: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .vertical
        layout.minimumInteritemSpacing = 16
        layout.minimumLineSpacing = 24
        layout.sectionInset = UIEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)
        
        let collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.backgroundColor = .systemBackground
        collectionView.showsVerticalScrollIndicator = true
        return collectionView
    }()
    
    private let emptyStateLabel: UILabel = {
        let label = UILabel()
        label.text = "No items to display."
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
    
    // Data
    private var shopItems: [ShopItem] = []
    private var myItems: [UserItem] = []
    private var activeThemeKey: String = "default"
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupConstraints()
        setupActions()
        setupThemeSupport()
        loadData()
        loadXP()
        
        // XP updates
        NotificationCenter.default.addObserver(self, selector: #selector(xpUpdated), name: .tasksUpdated, object: nil)
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
        removeThemeObserver()
    }
    
    override func applyThemeToSubviews() {
        super.applyThemeToSubviews()
        let theme = ThemeManager.shared.currentTheme
        collectionView.backgroundColor = theme.backgroundColor
        emptyStateLabel.textColor = theme.primaryTextColor
        xpLabel.textColor = theme.primaryButtonColor
        
        collectionView.reloadData()
    }
    
    // Setup
    private func setupUI() {
        view.backgroundColor = .systemBackground
        title = "Rewards"
        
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
        collectionView.register(RewardItemCell.self, forCellWithReuseIdentifier: "RewardItemCell")
        
        view.addSubview(titleLabel)
        view.addSubview(xpLabel)
        view.addSubview(segmentedControl)
        view.addSubview(collectionView)
        view.addSubview(emptyStateLabel)
        view.addSubview(activityIndicator)
    }
    
    private func setupConstraints() {
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        xpLabel.translatesAutoresizingMaskIntoConstraints = false
        segmentedControl.translatesAutoresizingMaskIntoConstraints = false
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        emptyStateLabel.translatesAutoresizingMaskIntoConstraints = false
        activityIndicator.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20),
            titleLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            titleLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            
            xpLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 8),
            xpLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            xpLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            
            segmentedControl.topAnchor.constraint(equalTo: xpLabel.bottomAnchor, constant: 8),
            segmentedControl.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 40),
            segmentedControl.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -40),
            
            collectionView.topAnchor.constraint(equalTo: segmentedControl.bottomAnchor, constant: 20),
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
    
    private func setupActions() {
        segmentedControl.addTarget(self, action: #selector(segmentChanged), for: .valueChanged)
    }
    
    // Data
    private func loadData() {
        activityIndicator.startAnimating()
        emptyStateLabel.isHidden = true
        
        // Load active theme to mark default active/inactive
        TaskStore.shared.getActiveThemeKey { [weak self] key in
            guard let self = self else { return }
            self.activeThemeKey = key
            
            TaskStore.shared.fetchShopData { [weak self] shopItems, userItems in
                DispatchQueue.main.async {
                    guard let self = self else { return }
                    self.activityIndicator.stopAnimating()
                    self.shopItems = shopItems
                    self.myItems = userItems
                    self.injectDefaultItem()
                    self.collectionView.reloadData()
                    self.updateEmptyState()
                }
            }
        }
    }
    
    private func loadXP() {
        TaskStore.shared.getXP { [weak self] xp in
            DispatchQueue.main.async {
                self?.xpLabel.text = "XP: \(xp)"
            }
        }
    }
    
    // Add default to My Items
    private func injectDefaultItem() {
        let hasDefault = myItems.contains(where: { $0.themeKey == "default" })
        if !hasDefault {
            let defaultItem = UserItem(
                id: "__default__",
                item: "Default Background",
                cost: 0,
                themeKey: "default",
                isActive: activeThemeKey == "default"
            )
            myItems.insert(defaultItem, at: 0)
        } else {
            myItems = myItems.map { item in
                var mutable = item
                if item.themeKey == "default" {
                    mutable.isActive = (activeThemeKey == "default")
                }
                return mutable
            }
        }
    }
    
    private func updateEmptyState() {
        let segment = Segment(rawValue: segmentedControl.selectedSegmentIndex) ?? .shop
        switch segment {
        case .shop:
            emptyStateLabel.text = "No items available in the shop.\nCheck back later!"
            emptyStateLabel.isHidden = !shopItems.isEmpty
        case .myItems:
            emptyStateLabel.text = "You don't own any items yet.\nEarn XP and buy some in the shop!"
            emptyStateLabel.isHidden = !myItems.isEmpty
        }
    }
    
    // Actions
    @objc private func backButtonTapped() {
        navigationController?.popViewController(animated: true)
    }
    
    @objc private func homeButtonTapped() {
        navigationController?.popToRootViewController(animated: true)
    }
    
    @objc private func segmentChanged() {
        collectionView.reloadData()
        updateEmptyState()
    }
    
    private func handleBuy(item: ShopItem) {
        TaskStore.shared.purchaseItem(item) { [weak self] result in
            DispatchQueue.main.async {
                guard let self = self else { return }
                switch result {
                case .success:
                    self.loadData()
                    self.loadXP()
                case .failure(let error):
                    let alert = UIAlertController(
                        title: "Purchase Failed",
                        message: error.localizedDescription,
                        preferredStyle: .alert
                    )
                    alert.addAction(UIAlertAction(title: "OK", style: .default))
                    self.present(alert, animated: true)
                }
            }
        }
    }
    
    @objc private func xpUpdated() {
        loadXP()
    }
    
    private func handleActivate(item: UserItem) {
        // Special handling for default background (no stored myItems doc required)
        if item.themeKey == "default" {
            TaskStore.shared.activateDefaultTheme { [weak self] result in
                DispatchQueue.main.async {
                    guard let self = self else { return }
                    switch result {
                    case .success:
                        self.loadData()
                        self.loadXP()
                    case .failure(let error):
                        let alert = UIAlertController(
                            title: "Activation Failed",
                            message: error.localizedDescription,
                            preferredStyle: .alert
                        )
                        alert.addAction(UIAlertAction(title: "OK", style: .default))
                        self.present(alert, animated: true)
                    }
                }
            }
            return
        }
        
        TaskStore.shared.activateUserItem(item) { [weak self] result in
            DispatchQueue.main.async {
                guard let self = self else { return }
                switch result {
                case .success:
                    self.loadData()
                case .failure(let error):
                    let alert = UIAlertController(
                        title: "Activation Failed",
                        message: error.localizedDescription,
                        preferredStyle: .alert
                    )
                    alert.addAction(UIAlertAction(title: "OK", style: .default))
                    self.present(alert, animated: true)
                }
            }
        }
    }
}

extension RewardsViewController: UICollectionViewDataSource {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        let segment = Segment(rawValue: segmentedControl.selectedSegmentIndex) ?? .shop
        switch segment {
        case .shop:
            return shopItems.count
        case .myItems:
            return myItems.count
        }
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "RewardItemCell", for: indexPath) as! RewardItemCell
        let segment = Segment(rawValue: segmentedControl.selectedSegmentIndex) ?? .shop
        switch segment {
        case .shop:
            let item = shopItems[indexPath.item]
            cell.configureForShop(item: item) { [weak self] in
                self?.handleBuy(item: item)
            }
        case .myItems:
            let item = myItems[indexPath.item]
            cell.configureForMyItem(item: item) { [weak self] in
                self?.handleActivate(item: item)
            }
        }
        return cell
    }
}

extension RewardsViewController: UICollectionViewDelegateFlowLayout {
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        let padding: CGFloat = 40
        let spacing: CGFloat = 16
        let itemsPerRow: CGFloat = 1
        let availableWidth = collectionView.bounds.width - padding - spacing
        let itemWidth = availableWidth / itemsPerRow
        let itemHeight: CGFloat = 90
        return CGSize(width: itemWidth, height: itemHeight)
    }
}

class RewardItemCell: UICollectionViewCell {
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 18, weight: .semibold)
        label.textColor = .label
        label.numberOfLines = 2
        return label
    }()
    
    private let detailLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 14, weight: .regular)
        label.textColor = .secondaryLabel
        label.numberOfLines = 2
        return label
    }()
    
    private let actionButton: UIButton = {
        let button = UIButton(type: .system)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
        button.layer.cornerRadius = 10
        button.contentEdgeInsets = UIEdgeInsets(top: 8, left: 16, bottom: 8, right: 16)
        return button
    }()
    
    private var actionHandler: (() -> Void)?
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupUI() {
        let theme = ThemeManager.shared.currentTheme
        contentView.backgroundColor = theme.primaryButtonColor.withAlphaComponent(0.3)
        contentView.layer.cornerRadius = 12
        
        contentView.addSubview(titleLabel)
        contentView.addSubview(detailLabel)
        contentView.addSubview(actionButton)
        
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        detailLabel.translatesAutoresizingMaskIntoConstraints = false
        actionButton.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
            titleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12),
            titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: actionButton.leadingAnchor, constant: -8),
            
            detailLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 4),
            detailLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12),
            detailLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12),
            detailLabel.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor, constant: -12),
            
            actionButton.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            actionButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12)
        ])
        
        actionButton.addTarget(self, action: #selector(buttonTapped), for: .touchUpInside)
    }
    
    func configureForShop(item: ShopItem, onTap: @escaping () -> Void) {
        let theme = ThemeManager.shared.currentTheme
        titleLabel.text = item.item
        detailLabel.text = "Cost: \(item.cost) XP"
        actionButton.setTitle("Buy", for: .normal)
        actionButton.backgroundColor = theme.primaryButtonColor
        actionButton.setTitleColor(.white, for: .normal)
        contentView.backgroundColor = theme.primaryButtonColor.withAlphaComponent(0.3)
        actionHandler = onTap
    }
    
    func configureForMyItem(item: UserItem, onTap: @escaping () -> Void) {
        let theme = ThemeManager.shared.currentTheme
        titleLabel.text = item.item
        detailLabel.text = item.isActive ? "Currently active" : "Tap to activate this theme"
        actionButton.setTitle(item.isActive ? "Active" : "Activate", for: .normal)
        actionButton.backgroundColor = item.isActive ? .systemGreen : theme.primaryButtonColor
        actionButton.setTitleColor(.white, for: .normal)
        contentView.backgroundColor = theme.primaryButtonColor.withAlphaComponent(0.3)
        actionHandler = onTap
    }
    
    @objc private func buttonTapped() {
        actionHandler?()
    }
}
