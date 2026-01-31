import Foundation

enum APIConfiguration {
    static var baseURL: URL? {
        guard let value = Bundle.main.object(forInfoDictionaryKey: "API_BASE_URL") as? String,
              !value.isEmpty else {
            return nil
        }
        return URL(string: value)
    }

    static var apiToken: String? {
        guard let value = Bundle.main.object(forInfoDictionaryKey: "API_TOKEN") as? String,
              !value.isEmpty else {
            return nil
        }
        return value
    }
}
