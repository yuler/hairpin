import Foundation
import Testing
import HairpinKit

@Test("PK diagnostics retain only recent events and omit private error payloads")
func pkMatchLog() {
    var log = PKMatchLog()
    for i in 0..<30 { log.record("attempt \(i)") }
    let error = NSError(domain: "GKErrorDomain", code: 2, userInfo: [NSLocalizedDescriptionKey: "private"])
    log.record("findMatch", error: error, at: Date(timeIntervalSince1970: 0))
    #expect(log.events.count == 30)
    #expect(log.events.first?.hasSuffix("attempt 1") == true)
    #expect(log.events.last == "1970-01-01T00:00:00Z findMatch GKErrorDomain 2")
}
