import Foundation

/// 网络请求响应
public struct NetworkResponse {
    public let data: Data?
    public let statusCode: Int
    public let headers: [AnyHashable: Any]
    public let error: Error?
    
    public var isSuccess: Bool {
        return error == nil && (200...299).contains(statusCode)
    }
}

/// 网络管理器错误
public enum NetworkError: Error {
    case invalidURL
    case requestFailed(Error)
    case invalidResponse
    case serverError(statusCode: Int, message: String?)
    case decodingFailed(Error)
    case noInternet
    case timeout
    case unknown
}

/// 网络管理器协议
public protocol NetworkManagerProtocol {
    func request(
        url: URL,
        method: String,
        headers: [String: String]?,
        body: Data?,
        completion: @escaping (NetworkResponse) -> Void
    )
    
    func get(
        url: URL,
        headers: [String: String]?,
        completion: @escaping (NetworkResponse) -> Void
    )
    
    func post(
        url: URL,
        headers: [String: String]?,
        body: Data?,
        completion: @escaping (NetworkResponse) -> Void
    )
    
    func put(
        url: URL,
        headers: [String: String]?,
        body: Data?,
        completion: @escaping (NetworkResponse) -> Void
    )
    
    func delete(
        url: URL,
        headers: [String: String]?,
        completion: @escaping (NetworkResponse) -> Void
    )
}

/// 网络管理器实现
public class NetworkManager: NetworkManagerProtocol {
    public static let shared = NetworkManager()
    
    private let session: URLSession
    private let logger = Logger.shared
    
    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30.0
        config.timeoutIntervalForResource = 60.0
        session = URLSession(configuration: config)
    }
    
    public func request(
        url: URL,
        method: String,
        headers: [String: String]? = nil,
        body: Data? = nil,
        completion: @escaping (NetworkResponse) -> Void
    ) {
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.httpBody = body
        
        // 设置通用头部
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
        // 添加自定义头部
        if let headers = headers {
            for (key, value) in headers {
                request.setValue(value, forHTTPHeaderField: key)
            }
        }
        
        logger.debug("开始请求: \(method) \(url.absoluteString)")
        if let headers = headers {
            logger.debug("请求头: \(headers)")
        }
        if let body = body, let bodyString = String(data: body, encoding: .utf8) {
            logger.debug("请求体: \(bodyString)")
        }
        
        let task = session.dataTask(with: request) { [weak self] data, response, error in
            guard let self = self else { return }
            
            let httpResponse = response as? HTTPURLResponse
            let statusCode = httpResponse?.statusCode ?? 0
            let headers = httpResponse?.allHeaderFields ?? [:]
            
            self.logger.debug("请求完成: \(method) \(url.absoluteString), 状态码: \(statusCode)")
            if let error = error {
                self.logger.error("请求错误: \(error.localizedDescription)")
            }
            if let data = data, let responseString = String(data: data, encoding: .utf8) {
                self.logger.debug("响应数据: \(responseString)")
            }
            
            let networkResponse = NetworkResponse(
                data: data,
                statusCode: statusCode,
                headers: headers,
                error: error
            )
            
            completion(networkResponse)
        }
        
        task.resume()
    }
    
    public func get(
        url: URL,
        headers: [String: String]? = nil,
        completion: @escaping (NetworkResponse) -> Void
    ) {
        request(url: url, method: "GET", headers: headers, body: nil, completion: completion)
    }
    
    public func post(
        url: URL,
        headers: [String: String]? = nil,
        body: Data? = nil,
        completion: @escaping (NetworkResponse) -> Void
    ) {
        request(url: url, method: "POST", headers: headers, body: body, completion: completion)
    }
    
    public func put(
        url: URL,
        headers: [String: String]? = nil,
        body: Data? = nil,
        completion: @escaping (NetworkResponse) -> Void
    ) {
        request(url: url, method: "PUT", headers: headers, body: body, completion: completion)
    }
    
    public func delete(
        url: URL,
        headers: [String: String]? = nil,
        completion: @escaping (NetworkResponse) -> Void
    ) {
        request(url: url, method: "DELETE", headers: headers, body: nil, completion: completion)
    }
}

// MARK: - JSON Helper Extensions
extension NetworkManager {
    /// 发送JSON请求并解码响应
    public func requestJSON<T: Decodable>(
        url: URL,
        method: String,
        headers: [String: String]? = nil,
        body: Encodable? = nil,
        completion: @escaping (Result<T, NetworkError>) -> Void
    ) {
        var bodyData: Data? = nil
        
        if let body = body {
            do {
                bodyData = try JSONEncoder().encode(body)
            } catch {
                completion(.failure(.decodingFailed(error)))
                return
            }
        }
        
        request(url: url, method: method, headers: headers, body: bodyData) { response in
            if let error = response.error {
                completion(.failure(.requestFailed(error)))
                return
            }
            
            guard (200...299).contains(response.statusCode) else {
                let errorMessage = response.data.flatMap { String(data: $0, encoding: .utf8) }
                completion(.failure(.serverError(statusCode: response.statusCode, message: errorMessage)))
                return
            }
            
            guard let data = response.data else {
                completion(.failure(.invalidResponse))
                return
            }
            
            do {
                let decoder = JSONDecoder()
                decoder.keyDecodingStrategy = .convertFromSnakeCase
                let result = try decoder.decode(T.self, from: data)
                completion(.success(result))
            } catch {
                completion(.failure(.decodingFailed(error)))
            }
        }
    }
    
    /// 发送GET请求并解码JSON响应
    public func getJSON<T: Decodable>(
        url: URL,
        headers: [String: String]? = nil,
        completion: @escaping (Result<T, NetworkError>) -> Void
    ) {
        requestJSON(url: url, method: "GET", headers: headers, completion: completion)
    }
    
    /// 发送POST请求并解码JSON响应
    public func postJSON<T: Decodable, U: Encodable>(
        url: URL,
        headers: [String: String]? = nil,
        body: U,
        completion: @escaping (Result<T, NetworkError>) -> Void
    ) {
        requestJSON(url: url, method: "POST", headers: headers, body: body, completion: completion)
    }
}

extension Encodable {
    func toJSON() -> [String: Any]? {
        guard let data = try? JSONEncoder().encode(self) else { return nil }
        return try? JSONSerialization.jsonObject(with: data, options: .allowFragments) as? [String: Any]
    }
} 