import Foundation

struct AttentionSnapshot: Equatable {
    var faceDetected: Bool
    var attentionDirected: Bool
    var confidence: Double
    var yaw: Double?
    var roll: Double?
    var timestamp: Date = Date()

    static let idle = AttentionSnapshot(
        faceDetected: false,
        attentionDirected: false,
        confidence: 0,
        yaw: nil,
        roll: nil
    )
}
