import os

public enum EdenLog {
    public static let simulation = Logger(subsystem: "com.projecteden.Eden", category: "simulation")
    public static let app = Logger(subsystem: "com.projecteden.Eden", category: "app")

    public static func info(_ logger: Logger, _ message: String) {
        logger.info("\(message, privacy: .public)")
    }

    public static func error(_ logger: Logger, _ message: String) {
        logger.error("\(message, privacy: .public)")
    }
}
