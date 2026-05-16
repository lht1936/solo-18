import Foundation
import LocalAuthentication

struct PasswordEntry: Codable, Identifiable {
    let id: UUID
    var title: String
    var username: String
    var password: String
    var url: String?
    var notes: String?
    var createdAt: Date
    var updatedAt: Date
    
    init(id: UUID = UUID(), title: String, username: String, password: String, url: String? = nil, notes: String? = nil) {
        self.id = id
        self.title = title
        self.username = username
        self.password = password
        self.url = url
        self.notes = notes
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}

class PasswordStore {
    static let shared = PasswordStore()
    
    private let fileName = "encryptedPasswords.dat"
    
    private var fileURL: URL {
        let paths = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)
        let appSupportDir = paths[0].appendingPathComponent("SecurePasswordManager", isDirectory: true)
        
        if !FileManager.default.fileExists(atPath: appSupportDir.path) {
            try? FileManager.default.createDirectory(at: appSupportDir, withIntermediateDirectories: true)
        }
        
        return appSupportDir.appendingPathComponent(fileName)
    }
    
    private init() {}
    
    func savePasswords(_ entries: [PasswordEntry]) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(entries)
        
        let encryptedData = try SecureEnclaveManager.shared.encrypt(data: data)
        try encryptedData.write(to: fileURL, options: .atomic)
    }
    
    func loadPasswords() throws -> [PasswordEntry] {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return []
        }
        
        let encryptedData = try Data(contentsOf: fileURL)
        let decryptedData = try SecureEnclaveManager.shared.decrypt(data: encryptedData)
        
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let entries = try decoder.decode([PasswordEntry].self, from: decryptedData)
        
        return entries
    }
    
    func addPassword(title: String, username: String, password: String, url: String? = nil, notes: String? = nil) throws {
        var entries = try loadPasswords()
        let entry = PasswordEntry(title: title, username: username, password: password, url: url, notes: notes)
        entries.append(entry)
        try savePasswords(entries)
    }
    
    func updatePassword(_ entry: PasswordEntry) throws {
        var entries = try loadPasswords()
        if let index = entries.firstIndex(where: { $0.id == entry.id }) {
            var updatedEntry = entry
            updatedEntry.updatedAt = Date()
            entries[index] = updatedEntry
            try savePasswords(entries)
        }
    }
    
    func deletePassword(_ entry: PasswordEntry) throws {
        var entries = try loadPasswords()
        entries.removeAll { $0.id == entry.id }
        try savePasswords(entries)
    }
    
    func authenticateUser(reason: String, completion: @escaping (Bool, Error?) -> Void) {
        let context = LAContext()
        var error: NSError?
        
        if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
            context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason) { success, error in
                DispatchQueue.main.async {
                    completion(success, error)
                }
            }
        } else if context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) {
            context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { success, error in
                DispatchQueue.main.async {
                    completion(success, error)
                }
            }
        } else {
            DispatchQueue.main.async {
                completion(false, error)
            }
        }
    }
}
