import Foundation
import Security

/// 存储策略
public enum StorageStrategy {
    case secureEnclave  // 使用钥匙串安全存储
    case userDefaults   // 使用UserDefaults存储非敏感数据
    case memory         // 仅存储在内存中
}

/// 存储错误
public enum StorageError: Error {
    case itemNotFound
    case dataConversionFailed
    case accessFailed(OSStatus)
    case saveFailed(OSStatus)
    case deleteFailed(OSStatus)
    case encryptionError
}

/// 存储管理器协议
public protocol StorageManagerProtocol {
    func saveString(_ value: String, forKey key: String) throws
    func getString(forKey key: String) throws -> String
    func saveData(_ value: Data, forKey key: String) throws
    func getData(forKey key: String) throws -> Data
    func removeItem(forKey key: String) throws
    func clearAll() throws
}

/// 存储管理器实现
public class StorageManager: StorageManagerProtocol {
    public static let shared = StorageManager()
    
    private let logger = Logger.shared
    private let serviceName: String
    private let strategy: StorageStrategy
    private var memoryStorage: [String: Any] = [:]
    
    private init() {
        self.serviceName = Bundle.main.bundleIdentifier ?? "com.nexuspanel.auth"
        self.strategy = .secureEnclave
    }
    
    // MARK: - Public Methods
    
    public func saveString(_ value: String, forKey key: String) throws {
        guard let data = value.data(using: .utf8) else {
            throw StorageError.dataConversionFailed
        }
        try saveData(data, forKey: key)
    }
    
    public func getString(forKey key: String) throws -> String {
        let data = try getData(forKey: key)
        guard let string = String(data: data, encoding: .utf8) else {
            throw StorageError.dataConversionFailed
        }
        return string
    }
    
    public func saveData(_ value: Data, forKey key: String) throws {
        switch strategy {
        case .secureEnclave:
            try saveToKeychain(value, forKey: key)
        case .userDefaults:
            UserDefaults.standard.set(value, forKey: key)
        case .memory:
            memoryStorage[key] = value
        }
    }
    
    public func getData(forKey key: String) throws -> Data {
        switch strategy {
        case .secureEnclave:
            return try getFromKeychain(forKey: key)
        case .userDefaults:
            guard let data = UserDefaults.standard.data(forKey: key) else {
                throw StorageError.itemNotFound
            }
            return data
        case .memory:
            guard let data = memoryStorage[key] as? Data else {
                throw StorageError.itemNotFound
            }
            return data
        }
    }
    
    public func removeItem(forKey key: String) throws {
        switch strategy {
        case .secureEnclave:
            try removeFromKeychain(forKey: key)
        case .userDefaults:
            UserDefaults.standard.removeObject(forKey: key)
        case .memory:
            memoryStorage.removeValue(forKey: key)
        }
    }
    
    public func clearAll() throws {
        switch strategy {
        case .secureEnclave:
            try clearAllFromKeychain()
        case .userDefaults:
            let domain = Bundle.main.bundleIdentifier!
            UserDefaults.standard.removePersistentDomain(forName: domain)
        case .memory:
            memoryStorage.removeAll()
        }
    }
    
    // MARK: - Keychain Methods
    
    private func saveToKeychain(_ data: Data, forKey key: String) throws {
        let query = keychainQuery(forKey: key)
        
        var status = SecItemCopyMatching(query as CFDictionary, nil)
        
        if status == errSecSuccess {
            let attributesToUpdate: [String: Any] = [
                kSecValueData as String: data
            ]
            
            status = SecItemUpdate(query as CFDictionary, attributesToUpdate as CFDictionary)
            
            if status != errSecSuccess {
                throw StorageError.saveFailed(status)
            }
        } else if status == errSecItemNotFound {
            var newQuery = query
            newQuery[kSecValueData as String] = data
            
            status = SecItemAdd(newQuery as CFDictionary, nil)
            
            if status != errSecSuccess {
                throw StorageError.saveFailed(status)
            }
        } else {
            throw StorageError.accessFailed(status)
        }
        
        logger.debug("已保存数据到钥匙串: \(key)")
    }
    
    private func getFromKeychain(forKey key: String) throws -> Data {
        var query = keychainQuery(forKey: key)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        
        guard status == errSecSuccess else {
            throw StorageError.accessFailed(status)
        }
        
        guard let data = result as? Data else {
            throw StorageError.dataConversionFailed
        }
        
        return data
    }
    
    private func removeFromKeychain(forKey key: String) throws {
        let query = keychainQuery(forKey: key)
        let status = SecItemDelete(query as CFDictionary)
        
        if status != errSecSuccess && status != errSecItemNotFound {
            throw StorageError.deleteFailed(status)
        }
        
        logger.debug("已从钥匙串删除数据: \(key)")
    }
    
    private func clearAllFromKeychain() throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName
        ]
        
        let status = SecItemDelete(query as CFDictionary)
        
        if status != errSecSuccess && status != errSecItemNotFound {
            throw StorageError.deleteFailed(status)
        }
        
        logger.debug("已清空钥匙串数据")
    }
    
    private func keychainQuery(forKey key: String) -> [String: Any] {
        return [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecAttrService as String: serviceName,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
    }
}

// MARK: - Convenience Methods
extension StorageManager {
    public func saveCodable<T: Encodable>(_ value: T, forKey key: String) throws {
        let data = try JSONEncoder().encode(value)
        try saveData(data, forKey: key)
    }
    
    public func getCodable<T: Decodable>(forKey key: String) throws -> T {
        let data = try getData(forKey: key)
        return try JSONDecoder().decode(T.self, from: data)
    }
} 