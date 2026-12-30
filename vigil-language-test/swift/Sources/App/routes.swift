import Foundation
import Vapor

func routes(_ app: Application) throws {
    app.get("list") { req -> String in
        let name = try req.query.get(String.self, at: "name")
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/sh")
        task.arguments = ["-c", "ls reports/\(name)"]
        try task.run()
        return "ok"
    }

    app.get("list-safe") { req -> String in
        let name = try req.query.get(String.self, at: "name")
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/ls")
        task.arguments = ["--", "reports/\(name)"]
        try task.run()
        return "ok"
    }

    app.get("file") { req -> String in
        let name = try req.query.get(String.self, at: "name")
        return try String(contentsOfFile: "reports/" + name, encoding: .utf8)
    }

    app.get("file-safe") { req -> String in
        let name = try req.query.get(String.self, at: "name")
        let last = URL(fileURLWithPath: name).lastPathComponent
        return try String(contentsOfFile: "reports/" + last, encoding: .utf8)
    }
}
