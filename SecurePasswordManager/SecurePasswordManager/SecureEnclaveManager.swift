import Foundation
import Security
import LocalAuthentication

class SecureEnclaveManager {
    static let shared = SecureEnclaveManager()
    
    private let keyTag = "com.example.SecurePasswordManager.key"
    
    private init() {}
    
    func generateKey() throws -> SecKey {
        if let existingKey = try? getKey() {
            return existingKey
        }
        
        guard let accessControl = SecAccessControlCreateWithFlags(
            kCFAllocatorDefault,
            kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
            [.privateKeyUsage, .biometryAny, .or, .devicePasscode],
            nil
        ) else {
            throw SecureEnclaveError.accessControlCreationFailed
        }
        
        let attributes: [CFString: Any] = [
            kSecAttrKeyType: kSecAttrKeyTypeECSECPrimeRandom,
            kSecAttrKeySizeInBits: 256,
            kSecAttrTokenID: kSecAttrTokenIDSecureEnclave,
            kSecPrivateKeyAttrs: [
                kSecAttrIsPermanent: true,
                kSecAttrApplicationTag: keyTag.data(using: .utf8)!,
                kSecAttrAccessControl: accessControl
            ] as [CFString: Any]
        ]
        
        var error: Unmanaged<CFError>?
        guard let privateKey = SecKeyCreateRandomKey(attributes as CFDictionary, &error) else {
            if let error = error?.takeRetainedValue() {
                throw SecureEnclaveError.keyGenerationFailed(error as Error)
            }
            throw SecureEnclaveError.keyGenerationFailed(nil)
        }
        
        return privateKey
    }
    
    func getKey() throws -> SecKey? {
        let query: [CFString: Any] = [
            kSecClass: kSecClassKey,
            kSecAttrApplicationTag: keyTag.data(using: .utf8)!,
            kSecAttrKeyType: kSecAttrKeyTypeECSECPrimeRandom,
            kSecReturnRef: true
        ]
        
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        
        guard status == errSecSuccess else {
            if status == errSecItemNotFound {
                return nil
            }
            throw SecureEnclaveError.keyLookupFailed(status)
        }
        
        return (item as! SecKey)
    }
    
    func encrypt(data: Data) throws -> Data {
        let key = try generateKey()
        guard let publicKey = SecKeyCopyPublicKey(key) else {
            throw SecureEnclaveError.publicKeyExtractionFailed
        }
        
        let algorithm: SecKeyAlgorithm = .eciesEncryptionCofactorVariableIVX963SHA256AESGCM
        
        guard SecKeyIsAlgorithmSupported(publicKey, .encrypt, algorithm) else {
            throw SecureEnclaveError.algorithmNotSupported
        }
        
        var error: Unmanaged<CFError>?
        guard let encryptedData = SecKeyCreateEncryptedData(
            publicKey,
            algorithm,
            data as CFData,
            &error
        ) as Data? else {
            if let error = error?.takeRetainedValue() {
                throw SecureEnclaveError.encryptionFailed(error as Error)
            }
            throw SecureEnclaveError.encryptionFailed(nil)
        }
        
        return encryptedData
    }
    
    func decrypt(data: Data, context: LAContext? = nil) throws -> Data {
        guard let key = try getKey() else {
            throw SecureEnclaveError.keyNotFound
        }
        
        let algorithm: SecKeyAlgorithm = .eciesEncryptionCofactorVariableIVX963SHA256AESGCM
        
        guard SecKeyIsAlgorithmSupported(key, .decrypt, algorithm) else {
            throw SecureEnclaveError.algorithmNotSupported
        }
        
        var error: Unmanaged<CFError>?
        guard let decryptedData = SecKeyCreateDecryptedData(
            key,
            algorithm,
            data as CFData,
            &error
        ) as Data? else {
            if let error = error?.takeRetainedValue() {
                throw SecureEnclaveError.decryptionFailed(error as Error)
            }
            throw SecureEnclaveError.decryptionFailed(nil)
        }
        
        return decryptedData
    }
    
    func deleteKey() throws {
        let query: [CFString: Any] = [
            kSecClass: kSecClassKey,
            kSecAttrApplicationTag: keyTag.data(using: .utf8)!
        ]
        
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw SecureEnclaveError.keyDeletionFailed(status)
        }
    }
}

enum SecureEnclaveError: Error, LocalizedError {
    case accessControlCreationFailed
    case keyGenerationFailed(Error?)
    case keyLookupFailed(OSStatus)
    case keyNotFound
    case publicKeyExtractionFailed
    case algorithmNotSupported
    case encryptionFailed(Error?)
    case decryptionFailed(Error?)
    case keyDeletionFailed(OSStatus)
    
    var errorDescription: String? {
        switch self {
        case .accessControlCreationFailed:
            return "无法创建访问控制"
        case .keyGenerationFailed(let error):
            return "密钥生成失败: \(error?.localizedDescription ?? "未知错误")"
        case .keyLookupFailed(let status):
            return "密钥查找失败: 状态码 \(status)"
        case .keyNotFound:
            return "未找到密钥"
        case .publicKeyExtractionFailed:
            return "公钥提取失败"
        case .algorithmNotSupported:
            return "不支持的加密算法"
        case .encryptionFailed(let error):
            return "加密失败: \(error?.localizedDescription ?? "未知错误")"
        case .decryptionFailed(let error):
            return "解密失败: \(error?.localizedDescription ?? "未知错误")"
        case .keyDeletionFailed(let status):
            return "密钥删除失败: 状态码 \(status)"
        }
    }
}
