import Foundation
#if canImport(Security)
import Security
#endif

public enum SecretKey: String, Sendable, CaseIterable {
    case plantNet = "savia.plantnet"
    case gemini = "savia.gemini"
}

public enum SecretStoreError: Error, Sendable, Equatable {
    case emptyValue
    case storageFailure(Int32)
}

public protocol SecretStore: Sendable {
    func save(_ secret: String, for key: SecretKey) async throws
    func read(for key: SecretKey) async -> String?
    func delete(for key: SecretKey) async
    func maskedSuffix(for key: SecretKey) async -> String?
}

public extension SecretStore {
    func maskedSuffix(for key: SecretKey) async -> String? {
        guard let value = await read(for: key), !value.isEmpty else { return nil }
        return String(value.suffix(4))
    }
}

/// Almacén en memoria para tests automatizados (nunca toca el Llavero real).
public actor InMemorySecretStore: SecretStore {
    private var values: [SecretKey: String] = [:]

    public init() {}

    public func save(_ secret: String, for key: SecretKey) throws {
        let cleaned = secret.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { throw SecretStoreError.emptyValue }
        values[key] = cleaned
    }

    public func read(for key: SecretKey) -> String? {
        values[key]
    }

    public func delete(for key: SecretKey) {
        values.removeValue(forKey: key)
    }
}

#if canImport(Security)
/// Almacén real cifrado en el Llavero de iOS/macOS (@REQ-080).
public actor KeychainSecretStore: SecretStore {
    private let servicePrefix: String

    public init(servicePrefix: String = "dev.savia.secrets") {
        self.servicePrefix = servicePrefix
    }

    public func save(_ secret: String, for key: SecretKey) throws {
        let cleaned = secret.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { throw SecretStoreError.emptyValue }
        let data = Data(cleaned.utf8)

        delete(for: key)

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: servicePrefix,
            kSecAttrAccount as String: key.rawValue,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
        ]
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw SecretStoreError.storageFailure(status)
        }
    }

    public func read(for key: SecretKey) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: servicePrefix,
            kSecAttrAccount as String: key.rawValue,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    public func delete(for key: SecretKey) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: servicePrefix,
            kSecAttrAccount as String: key.rawValue,
        ]
        SecItemDelete(query as CFDictionary)
    }
}
#endif
