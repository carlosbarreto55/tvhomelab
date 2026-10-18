import os

extension Logger {
    private static let subsystem = "com.carloseduardo.TVRemote"

    static let tv = Logger(subsystem: subsystem, category: "tv")
    static let model = Logger(subsystem: subsystem, category: "model")
}
