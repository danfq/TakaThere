import Foundation
import Security

/**
 * keeps the read token in the login keychain instead of user defaults
 */
enum Keychain {
    #if SCREENSHOTS
    // never touches the real token, so screenshots cannot trigger a keychain prompt
    private static let service = "dev.danfq.takathere.screenshots"
    #else
    private static let service = "dev.danfq.takathere"
    #endif
    private static let account = "token"

    private static var query: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }

    /**
     * read the stored token
     *
     * @returns token, nil when none is stored
     */
    static func token() -> String? {
        var search = query
        search[kSecReturnData as String] = true
        search[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: AnyObject?
        guard SecItemCopyMatching(search as CFDictionary, &result) == errSecSuccess,
            let data = result as? Data
        else { return nil }

        return String(data: data, encoding: .utf8)
    }

    /**
     * store a token, an empty one removes it
     *
     * @param token raw token
     */
    static func setToken(_ token: String) {
        SecItemDelete(query as CFDictionary)

        guard !token.isEmpty else { return }

        var item = query
        item[kSecValueData as String] = Data(token.utf8)
        SecItemAdd(item as CFDictionary, nil)
    }
}
