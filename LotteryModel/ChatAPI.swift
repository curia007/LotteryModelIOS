import Foundation

struct ChatState: Codable {
    struct Turn: Codable {
        let role: String
        let content: String
    }

    var draw: String?
    var action: String?
    var mode: String?
    var strategy: String?
    var count: Int?
    var limit: Int?
    var general: [Turn]?
}

struct ChatReply: Decodable {
    let state: ChatState
    let text: String
    let tickets: [String]?
    let table: [FrequencyRow]?
}

struct FrequencyRow: Decodable, Identifiable {
    let digit: String
    let first: Int
    let second: Int
    let third: Int

    var id: String { digit }

    init(from decoder: Decoder) throws {
        var values = try decoder.unkeyedContainer()
        digit = try values.decode(String.self)
        first = try values.decode(Int.self)
        second = try values.decode(Int.self)
        third = try values.decode(Int.self)
    }
}

struct ChatAPI {
    private struct RequestBody: Encodable {
        let message: String
        let state: ChatState
    }

    private struct ServerError: Decodable {
        let error: String
    }

    enum Failure: LocalizedError {
        case invalidAddress
        case usePrivateNetwork
        case invalidResponse
        case server(String)
        case unavailable

        var errorDescription: String? {
            switch self {
            case .invalidAddress:
                return "Enter the server address, such as http://192.168.1.42:8765."
            case .usePrivateNetwork:
                return "For HTTP, use your Mac’s private IPv4 address. Use HTTPS for other hosts."
            case .invalidResponse:
                return "The server didn’t return a chatbot response. Check that the address points to the Pick 3 chatbot on port 8765."
            case .server(let message):
                return message
            case .unavailable:
                return "Couldn’t reach the chatbot. Check the address, Wi‑Fi, and Local Network permission in Settings."
            }
        }
    }

    private final class RedirectBlocker: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
        func urlSession(
            _ session: URLSession,
            task: URLSessionTask,
            willPerformHTTPRedirection response: HTTPURLResponse,
            newRequest request: URLRequest,
            completionHandler: @escaping @Sendable (URLRequest?) -> Void
        ) {
            completionHandler(nil)
        }
    }

    private static let session = URLSession(
        configuration: .ephemeral,
        delegate: RedirectBlocker(),
        delegateQueue: nil
    )

    static func serverURL(_ address: String) throws -> URL {
        let cleaned = address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let parts = URLComponents(string: cleaned),
              let scheme = parts.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let host = parts.host, !host.isEmpty,
              parts.user == nil, parts.password == nil,
              parts.query == nil, parts.fragment == nil,
              parts.path.isEmpty || parts.path == "/",
              let url = parts.url else {
            throw Failure.invalidAddress
        }
        if let port = parts.port, !(1...65535).contains(port) {
            throw Failure.invalidAddress
        }
        if scheme == "http" && !isPrivateIPv4(host) {
            throw Failure.usePrivateNetwork
        }
        return url
    }

    private static func isPrivateIPv4(_ host: String) -> Bool {
        let pieces = host.split(separator: ".", omittingEmptySubsequences: false)
        let bytes = pieces.compactMap { UInt8($0) }
        guard pieces.count == 4, bytes.count == 4,
              zip(pieces, bytes).allSatisfy({ String($0.0) == String($0.1) }) else { return false }
        return bytes[0] == 10
            || (bytes[0] == 172 && (16...31).contains(bytes[1]))
            || (bytes[0] == 192 && bytes[1] == 168)
            || host == "127.0.0.1"
    }

    func send(_ message: String, to address: String, state: ChatState) async throws -> ChatReply {
        let url = try Self.serverURL(address).appendingPathComponent("chat")
        var request = URLRequest(url: url, timeoutInterval: 120)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.httpBody = try JSONEncoder().encode(RequestBody(message: message, state: state))
        let data: Data
        let result: URLResponse
        do {
            (data, result) = try await Self.session.data(for: request)
        } catch is URLError {
            throw Failure.unavailable
        }
        guard let response = result as? HTTPURLResponse else { throw Failure.invalidResponse }
        let decoder = JSONDecoder()
        guard (200...299).contains(response.statusCode) else {
            if let failure = try? decoder.decode(ServerError.self, from: data) {
                throw Failure.server(failure.error)
            }
            throw Failure.server("The server returned HTTP \(response.statusCode). Check the chatbot address.")
        }
        guard let reply = try? decoder.decode(ChatReply.self, from: data) else {
            throw Failure.invalidResponse
        }
        return reply
    }
}
