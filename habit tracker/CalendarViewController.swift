import UIKit
import EventKit

class CalendarViewController: UIViewController {
    
    // UI Elements
    private let calendarView: UICalendarView = {
        let view = UICalendarView()
        view.calendar = Calendar.current
        view.locale = .current
        view.fontDesign = .rounded
        view.availableDateRange = DateInterval(start: Date(timeIntervalSince1970: 0), end: Date.distantFuture)
        return view
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupConstraints()
        setupActions()
        setupThemeSupport()
    }
    
    deinit {
        removeThemeObserver()
    }
    
    // Setup Methods
    private func setupUI() {
        view.backgroundColor = .systemBackground
        title = "Calendar"
        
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
        
        // Calendar view
        view.addSubview(calendarView)
    }
    
    private func setupConstraints() {
        calendarView.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            calendarView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 0),
            calendarView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            calendarView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            calendarView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }
    
    private var completedDates: Set<String> = []
    
    private func setupActions() {
        // Focus on today
        if #available(iOS 16.0, *) {
            let today = Date()
            let components = Calendar.current.dateComponents([.year, .month, .day], from: today)
            calendarView.setVisibleDateComponents(components, animated: false)
            calendarView.selectionBehavior = UICalendarSelectionSingleDate(delegate: self)
            calendarView.delegate = self
            
            loadCompletedDates()
        }
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if #available(iOS 16.0, *) {
            loadCompletedDates()
        }
    }
    
    private func loadCompletedDates() {
        let activeTasks = TaskStore.shared.activeTasks()
        guard !activeTasks.isEmpty else {
            completedDates = []
            return
        }
        
        // Get date range for visible months (last 90 days and next 30 days)
        var dateComponents: [DateComponents] = []
        let calendar = Calendar.current
        let today = Date()
        
        for i in -90...30 {
            if let date = calendar.date(byAdding: .day, value: i, to: today) {
                dateComponents.append(calendar.dateComponents([.year, .month, .day], from: date))
            }
        }
        
        var allCompletedDates: Set<String> = []
        let group = DispatchGroup()
        
        // Check each date
        for components in dateComponents {
            guard let date = calendar.date(from: components) else { continue }
            let dateID = TaskStore.formatDateID(from: date)
            
            group.enter()
            var allCompleted = true
            var completedChecks = 0
            let totalTasks = activeTasks.count
            
            if totalTasks == 0 {
                group.leave()
                continue
            }
            
            for task in activeTasks {
                TaskStore.shared.checkDateResponse(taskId: task.id, dateID: dateID) { hasResponse, _ in
                    if !hasResponse {
                        allCompleted = false
                    }
                    completedChecks += 1
                    if completedChecks == totalTasks {
                        if allCompleted {
                            allCompletedDates.insert(dateID)
                        }
                        group.leave()
                    }
                }
            }
        }
        
        group.notify(queue: .main) { [weak self] in
            self?.completedDates = allCompletedDates
            if #available(iOS 16.0, *) {
                self?.calendarView.reloadDecorations(forDateComponents: dateComponents, animated: false)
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

@available(iOS 16.0, *)
extension CalendarViewController: UICalendarViewDelegate {
    func calendarView(_ calendarView: UICalendarView, decorationFor dateComponents: DateComponents) -> UICalendarView.Decoration? {
        guard let date = Calendar.current.date(from: dateComponents) else { return nil }
        let dateID = TaskStore.formatDateID(from: date)
        
        if completedDates.contains(dateID) {
            return .default(color: .systemGreen)
        }
        
        return nil
    }
}

@available(iOS 16.0, *)
extension CalendarViewController: UICalendarSelectionSingleDateDelegate {
    func dateSelection(_ selection: UICalendarSelectionSingleDate, didSelectDate dateComponents: DateComponents?) {
        guard let components = dateComponents,
              let date = Calendar.current.date(from: components) else { return }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let dateString = formatter.string(from: date)
        let tasksVC = CalendarTasksViewController()
        tasksVC.selectedDate = dateString
        navigationController?.pushViewController(tasksVC, animated: true)
    }
}
