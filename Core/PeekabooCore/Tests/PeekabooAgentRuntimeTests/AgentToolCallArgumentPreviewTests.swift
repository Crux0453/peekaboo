import Foundation
import Testing
@testable import PeekabooAgentRuntime

@Suite("Agent tool-call argument preview")
struct AgentToolCallArgumentPreviewTests {
    @Test
    func `redacts sensitive JSON keys recursively`() throws {
        let testApiKey = UUID().uuidString
        let testAuthorization = "Bearer " + UUID().uuidString
        let data = try JSONSerialization.data(withJSONObject: [
            "command": "echo ok",
            "apiKey": testApiKey,
            "nested": [
                "authorization": testAuthorization,
                "safe": "visible",
            ],
        ])

        let preview = AgentToolCallArgumentPreview.redacted(from: data)

        #expect(preview.contains("\"command\":\"echo ok\""))
        #expect(preview.contains("\"safe\":\"visible\""))
        #expect(!preview.contains(testApiKey))
        #expect(!preview.contains(testAuthorization))
        #expect(preview.contains("\"apiKey\":\"***\""))
        #expect(preview.contains("\"authorization\":\"***\""))
    }

    @Test
    func `redacts non-JSON secret patterns and truncates`() {
        let testToken = UUID().uuidString
        let raw = "token=\(testToken) " + String(repeating: "x", count: 400)
        let preview = AgentToolCallArgumentPreview.redacted(from: Data(raw.utf8), maxLength: 40)

        #expect(!preview.contains(testToken))
        #expect(preview.hasSuffix("…"))
        #expect(preview.count == 41)
    }
}
