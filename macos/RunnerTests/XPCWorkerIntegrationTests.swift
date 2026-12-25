import XCTest

final class XPCWorkerIntegrationTests: XCTestCase {
    private func waitForResponse(role: XPCServiceRole,
                                 _ body: @escaping (XPCWorkerClient, @escaping (NSDictionary?, Error?) -> Void) -> Void) -> NSDictionary {
        let client = XPCWorkerClient(role: role)
        let expectation = self.expectation(description: "XPC response")
        var response: NSDictionary?
        var receivedError: Error?
        body(client) { value, error in
            response = value
            receivedError = error
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 45)
        XCTAssertNil(receivedError)
        return response ?? [:]
    }

    func testServicesPing() {
        for role in [XPCServiceRole.documents, .network] {
            let response = waitForResponse(role: role) { client, completion in
                client.ping(completion: completion)
            }
            XCTAssertEqual(response["ok"] as? Bool, true)
            XCTAssertEqual(response["service"] as? String, role.serviceName)
        }
    }

    func testProductionJobsRemainFailClosed() throws {
        // The documents backend is registered (lot 595) and the render
        // role handler is activated (lot 596). The text fixture is not a
        // PDF, so the render job answers the honest render refusal of the
        // activated handler, never the empty-registry refusal; OCR keeps
        // the role_handler_unavailable refusal.
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("lestang-production-job-fixture.txt")
        try? FileManager.default.removeItem(at: url)
        try Data("production".utf8).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        let bookmark = try PowerBoxBookmark.createBookmarkData(for: url, readOnly: true)
        let documents = waitForResponse(role: .documents) { client, completion in
            client.runJob(["jobId": "lot-596-test", "role": "render",
                           "bookmark": bookmark], completion: completion)
        }
        XCTAssertEqual(documents["ok"] as? Bool, false)
        XCTAssertEqual(documents["backend"] as? String, "macos_app_sandbox")
        XCTAssertNotEqual(documents["errorCode"] as? String, "role_handler_unavailable")
        let renderError = documents["errorCode"] as? String
        XCTAssertTrue(renderError == "render_failed" ||
                      renderError == "pdfium_unavailable")

        let ocr = waitForResponse(role: .documents) { client, completion in
            client.runJob(["jobId": "lot-596-test", "role": "ocr",
                           "bookmark": bookmark], completion: completion)
        }
        XCTAssertEqual(ocr["ok"] as? Bool, false)
        XCTAssertEqual(ocr["errorCode"] as? String, "role_handler_unavailable")

        // The network production route keeps its own gate.
        let network = waitForResponse(role: .network) { client, completion in
            client.runJob(["jobId": "lot-596-test", "role": "network"], completion: completion)
        }
        XCTAssertEqual(network["ok"] as? Bool, false)
        XCTAssertEqual(network["errorCode"] as? String, "sandbox_backend_unavailable")
    }

    func testNetworkServiceRejectsDocumentRole() {
        let response = waitForResponse(role: .network) { client, completion in
            client.runJob(["jobId": "lot-591-test", "role": "render"], completion: completion)
        }
        XCTAssertEqual(response["errorCode"] as? String, "invalid_role")
    }

    func testProcessTreeLimitIsEnforced() {
        let response = waitForResponse(role: .documents) { client, completion in
            client.probe(["command": "process-limit"], completion: completion)
        }
        XCTAssertEqual(response["ok"] as? Bool, true)
        let result = response["result"] as? [String: Any]
        XCTAssertEqual(result?["processLimitExceeded"] as? Bool, true)
        XCTAssertEqual(result?["errorCode"] as? String, "process_limit_exceeded")
    }

    func testNetworkEntitlementIsolation() {
        let network = waitForResponse(role: .network) { client, completion in
            client.probe(["command": "network"], completion: completion)
        }
        XCTAssertEqual(network["ok"] as? Bool, true)
        XCTAssertEqual(network["networkClient"] as? String, "allowed")

        let documents = waitForResponse(role: .documents) { client, completion in
            client.probe(["command": "network"], completion: completion)
        }
        XCTAssertEqual(documents["ok"] as? Bool, true)
        XCTAssertEqual(documents["networkClient"] as? String, "refused")
    }

    func testPowerBoxBookmarkRoundTrip() throws {
        // Create the fixture inside the test host's own container. A shell
        // created /tmp fixture is outside the app sandbox and would require
        // the temporary absolute-path exception that this test must not rely on.
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("lestang-powerbox-fixture.txt")
        try Data("powerbox".utf8).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        let bookmark = try PowerBoxBookmark.createBookmarkData(for: url, readOnly: true)
        let response = waitForResponse(role: .documents) { client, completion in
            client.probe(["command": "powerbox", "bookmark": bookmark], completion: completion)
        }
        XCTAssertEqual(response["ok"] as? Bool, true, "PowerBox response: \(response)")
        let metadata = response["bookmark"] as? [String: Any]
        XCTAssertEqual(metadata?["size"] as? Int, 8)
        XCTAssertEqual(metadata?["readable"] as? Bool, true)
    }

    func testPersistentPowerBoxBookmarkRoundTrip() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("lestang-powerbox-persistent-fixture.txt")
        try? FileManager.default.removeItem(at: url)
        try Data("powerbox".utf8).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }

        let bookmark = try PowerBoxBookmark.createPersistentBookmarkData(for: url, readOnly: true)
        let contents = try PowerBoxBookmark.withResolvedPersistentURL(bookmark) { resolved -> String in
            String(decoding: try Data(contentsOf: resolved), as: UTF8.self)
        }
        XCTAssertEqual(contents, "powerbox")
    }

}
