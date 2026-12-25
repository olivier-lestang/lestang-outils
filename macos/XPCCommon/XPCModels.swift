import Foundation

enum XPCServiceRole: String {
    case documents
    case network

    var serviceName: String {
        switch self {
        case .documents:
            return "com.example.lestangOutils.DocumentsXPC"
        case .network:
            return "com.example.lestangOutils.NetworkXPC"
        }
    }

    var allowedJobRoles: Set<String> {
        switch self {
        case .documents:
            // Lot 600: the read role joins the documents service, the
            // structure reads answer the same supervised pdfium.
            return ["render", "read", "ocr", "image"]
        case .network:
            return ["network"]
        }
    }
}

enum XPCRequest {
    static func error(_ code: String, _ message: String) -> [String: Any] {
        ["ok": false, "errorCode": code, "message": message]
    }

    static func validateJob(_ request: [String: Any], serviceRole: XPCServiceRole) -> [String: Any]? {
        let forbidden = ["inputPath", "outputPath", "executable", "arguments", "helperPath", "resultJSON"]
        if forbidden.contains(where: { request[$0] != nil }) {
            return error("invalid_job", "Paths and executable arguments are not accepted by the XPC protocol.")
        }
        guard let jobID = request["jobId"] as? String,
              jobID.range(of: "^[A-Za-z0-9][A-Za-z0-9._-]{0,127}$", options: .regularExpression) != nil else {
            return error("invalid_job", "jobId must be a safe 1...128 character identifier.")
        }
        guard let role = request["role"] as? String,
              ["render", "read", "ocr", "image", "network"].contains(role) else {
            return error("invalid_job", "role must be render, read, ocr, image or network.")
        }
        guard serviceRole.allowedJobRoles.contains(role) else {
            return error("invalid_role", "This XPC service cannot execute the requested role.")
        }
        if let buildMode = request["buildMode"] as? String,
           !["debug", "profile", "release"].contains(buildMode) {
            return error("invalid_job", "buildMode must be debug, profile or release.")
        }
        if let rawLimits = request["limits"] {
            guard let limits = rawLimits as? [String: Any] else {
                return error("invalid_job", "limits must be a dictionary.")
            }
            let rules: [(String, ClosedRange<Int>)] = [
                ("memoryMiB", 64...65536),
                ("cpuSeconds", 1...86400),
                ("maxInputBytes", 0...1073741824),
                ("maxOutputBytes", 0...1073741824),
                ("maxProcesses", 1...64),
                ("wallClockSeconds", 1...86400),
                ("totalRAMMiB", 64...1048576)
            ]
            for (key, range) in rules {
                if let value = limits[key], !validInteger(value, range) {
                    return error("invalid_job", "\(key) is outside the accepted range.")
                }
            }
        }
        return nil
    }

    private static func validInteger(_ value: Any, _ range: ClosedRange<Int>) -> Bool {
        guard let number = value as? NSNumber else { return false }
        let integer = number.int64Value
        return Double(integer) == number.doubleValue &&
            integer >= Int64(range.lowerBound) && integer <= Int64(range.upperBound)
    }
}
