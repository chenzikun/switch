import Foundation

/// 日志级别枚举
public enum LogLevel: Int, Comparable {
    case debug = 0
    case info = 1
    case warn = 2
    case error = 3
    
    public static func < (lhs: LogLevel, rhs: LogLevel) -> Bool {
        return lhs.rawValue < rhs.rawValue
    }
}

/// 日志系统接口
public protocol LoggerProtocol {
    func log(_ level: LogLevel, message: String, file: String, function: String, line: Int)
    func debug(_ message: String, file: String, function: String, line: Int)
    func info(_ message: String, file: String, function: String, line: Int)
    func warn(_ message: String, file: String, function: String, line: Int)
    func error(_ message: String, file: String, function: String, line: Int)
}

/// 默认日志实现
public class Logger: LoggerProtocol {
    public static let shared = Logger()
    
    private var logLevel: LogLevel = .info
    private var dateFormatter: DateFormatter
    
    private init() {
        dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
    }
    
    public func setLogLevel(_ level: LogLevel) {
        self.logLevel = level
    }
    
    public func log(_ level: LogLevel, message: String, file: String = #file, function: String = #function, line: Int = #line) {
        if level >= logLevel {
            let fileName = URL(fileURLWithPath: file).lastPathComponent
            let logMessage = "[\(dateFormatter.string(from: Date()))] [\(levelString(level))] [\(fileName):\(line)] \(function): \(message)"
            
            // 在调试环境下打印日志
            #if DEBUG
            print(logMessage)
            #endif
            
            // 可以在这里添加日志写入文件或发送到远程服务的功能
        }
    }
    
    public func debug(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        log(.debug, message: message, file: file, function: function, line: line)
    }
    
    public func info(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        log(.info, message: message, file: file, function: function, line: line)
    }
    
    public func warn(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        log(.warn, message: message, file: file, function: function, line: line)
    }
    
    public func error(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        log(.error, message: message, file: file, function: function, line: line)
    }
    
    private func levelString(_ level: LogLevel) -> String {
        switch level {
        case .debug: return "DEBUG"
        case .info: return "INFO"
        case .warn: return "WARN"
        case .error: return "ERROR"
        }
    }
}

/// 便捷日志函数
public func logDebug(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
    Logger.shared.debug(message, file: file, function: function, line: line)
}

public func logInfo(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
    Logger.shared.info(message, file: file, function: function, line: line)
}

public func logWarn(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
    Logger.shared.warn(message, file: file, function: function, line: line)
}

public func logError(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
    Logger.shared.error(message, file: file, function: function, line: line)
} 