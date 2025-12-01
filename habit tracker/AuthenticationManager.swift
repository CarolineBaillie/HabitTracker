import Foundation
import Firebase
import FirebaseAuth
import FirebaseFirestore
import Combine

class AuthenticationManager: ObservableObject {
    static let shared = AuthenticationManager()
    
    @Published var isAuthenticated = false
    @Published var currentUser: User?
    private let firestore = Firestore.firestore()
    
    private init() {
        // Listen for authentication state changes
        Auth.auth().addStateDidChangeListener { [weak self] _, user in
            DispatchQueue.main.async {
                self?.currentUser = user
                self?.isAuthenticated = user != nil
                if let uid = user?.uid {
                    TaskStore.shared.startObserving(userId: uid)
                } else {
                    TaskStore.shared.stopObserving()
                }
            }
        }
    }
    
    // Authentication Methods
    
    func signUp(email: String, password: String, username: String, completion: @escaping (Result<User, Error>) -> Void) {
        Auth.auth().createUser(withEmail: email, password: password) { [weak self] result, error in
            DispatchQueue.main.async {
                if let error = error {
                    let nsError = error as NSError
                    print("Firebase SignUp error: domain=\(nsError.domain) code=\(nsError.code) desc=\(nsError.localizedDescription) userInfo=\(nsError.userInfo)")
                    completion(.failure(error))
                } else if let user = result?.user {
                    self?.currentUser = user
                    self?.isAuthenticated = true
                    // Create Firestore user doc and copy tasks
                    self?.createUserProfileAndSeedTasks(uid: user.uid, username: username) { profileResult in
                        switch profileResult {
                        case .success:
                            completion(.success(user))
                        case .failure(let profileError):
                            completion(.failure(profileError))
                        }
                    }
                }
            }
        }
    }

    private func createUserProfileAndSeedTasks(uid: String, username: String, completion: @escaping (Result<Void, Error>) -> Void) {
        // Create user
        let userDoc = firestore.collection("Users").document(uid)
        userDoc.setData(["username": username]) { [weak self] error in
            if let error = error {
                completion(.failure(error))
                return
            }
            // Read tasks from Task collection
            self?.firestore.collection("Tasks").getDocuments { snapshot, fetchError in
                if let fetchError = fetchError {
                    completion(.failure(fetchError))
                    return
                }
                guard let documents = snapshot?.documents else {
                    completion(.success(()))
                    return
                }
                // Load into users myTasks
                let batch = self?.firestore.batch()
                documents.forEach { doc in
                    let data = doc.data()
                    let taskPath = userDoc.collection("myTasks").document(doc.documentID)
                    batch?.setData([
                        "task": data["task"] ?? "",
                        "isActive": data["isActive"] ?? false
                    ], forDocument: taskPath)
                }
                batch?.commit { commitError in
                    if let commitError = commitError {
                        completion(.failure(commitError))
                    } else {
                        completion(.success(()))
                    }
                }
            }
        }
    }
    
    func signIn(email: String, password: String, completion: @escaping (Result<User, Error>) -> Void) {
        Auth.auth().signIn(withEmail: email, password: password) { [weak self] result, error in
            DispatchQueue.main.async {
                if let error = error {
                    let nsError = error as NSError
                    print("Firebase SignIn error: domain=\(nsError.domain) code=\(nsError.code) desc=\(nsError.localizedDescription) userInfo=\(nsError.userInfo)")
                    completion(.failure(error))
                } else if let user = result?.user {
                    self?.currentUser = user
                    self?.isAuthenticated = true
                    completion(.success(user))
                }
            }
        }
    }
    
    func signOut(completion: @escaping (Result<Void, Error>) -> Void) {
        do {
            try Auth.auth().signOut()
            DispatchQueue.main.async {
                self.currentUser = nil
                self.isAuthenticated = false
                completion(.success(()))
            }
        } catch {
            let nsError = error as NSError
            print("Firebase SignOut error: domain=\(nsError.domain) code=\(nsError.code) desc=\(nsError.localizedDescription) userInfo=\(nsError.userInfo)")
            completion(.failure(error))
        }
    }
    
    func resetPassword(email: String, completion: @escaping (Result<Void, Error>) -> Void) {
        Auth.auth().sendPasswordReset(withEmail: email) { error in
            DispatchQueue.main.async {
                if let error = error {
                    let nsError = error as NSError
                    print("Firebase ResetPassword error: domain=\(nsError.domain) code=\(nsError.code) desc=\(nsError.localizedDescription) userInfo=\(nsError.userInfo)")
                    completion(.failure(error))
                } else {
                    completion(.success(()))
                }
            }
        }
    }
}
