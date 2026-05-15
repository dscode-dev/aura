@preconcurrency import AVFoundation
import Vision

final class FaceCameraPerceptionService: NSObject, PerceptionService {
    var onSnapshot: ((AttentionSnapshot) -> Void)?

    private let session = AVCaptureSession()
    private let videoOutput = AVCaptureVideoDataOutput()
    private let captureQueue = DispatchQueue(label: "app.aura.camera.capture", qos: .userInitiated)
    private let visionQueue = DispatchQueue(label: "app.aura.camera.vision", qos: .userInitiated)
    private var isConfigured = false

    func start() async throws {
        let granted = await AVCaptureDevice.requestAccess(for: .video)
        guard granted else {
            throw AuraRuntimeError.permissionDenied("Camera access is required for ambient perception.")
        }

        try configureIfNeeded()

        if !session.isRunning {
            captureQueue.async { [session] in
                session.startRunning()
            }
        }
    }

    func stop() {
        if session.isRunning {
            captureQueue.async { [session] in
                session.stopRunning()
            }
        }
    }

    private func configureIfNeeded() throws {
        guard !isConfigured else { return }

        session.beginConfiguration()
        session.sessionPreset = .vga640x480

        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front) else {
            session.commitConfiguration()
            throw AuraRuntimeError.unavailable("Front camera is unavailable.")
        }

        let input = try AVCaptureDeviceInput(device: camera)
        guard session.canAddInput(input) else {
            session.commitConfiguration()
            throw AuraRuntimeError.unavailable("Unable to attach front camera input.")
        }
        session.addInput(input)

        videoOutput.alwaysDiscardsLateVideoFrames = true
        videoOutput.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
        ]
        videoOutput.setSampleBufferDelegate(self, queue: visionQueue)

        guard session.canAddOutput(videoOutput) else {
            session.commitConfiguration()
            throw AuraRuntimeError.unavailable("Unable to attach camera frame output.")
        }
        session.addOutput(videoOutput)

        if let connection = videoOutput.connection(with: .video) {
            if #available(iOS 17.0, *) {
                if connection.isVideoRotationAngleSupported(90) {
                    connection.videoRotationAngle = 90
                }
            } else {
                connection.videoOrientation = .portrait
            }
            connection.isVideoMirrored = true
        }

        session.commitConfiguration()
        isConfigured = true
    }

    private func publish(snapshot: AttentionSnapshot) {
        DispatchQueue.main.async { [onSnapshot] in
            onSnapshot?(snapshot)
        }
    }
}

extension FaceCameraPerceptionService: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let frameTimestamp = Date()

        let request = VNDetectFaceLandmarksRequest { [weak self] request, _ in
            guard let self else { return }
            let faces = request.results as? [VNFaceObservation] ?? []
            guard let primaryFace = faces.max(by: { $0.confidence < $1.confidence }) else {
                self.publish(snapshot: .idle)
                return
            }

            let yaw = primaryFace.yaw?.doubleValue
            let roll = primaryFace.roll?.doubleValue
            let yawScore = yaw.map { max(0, 1 - abs($0) / 0.55) } ?? 0.65
            let rollScore = roll.map { max(0, 1 - abs($0) / 0.65) } ?? 0.75
            let confidence = min(1, Double(primaryFace.confidence) * 0.55 + yawScore * 0.3 + rollScore * 0.15)
            let attentionDirected = confidence > 0.58

            self.publish(
                snapshot: AttentionSnapshot(
                    faceDetected: true,
                    attentionDirected: attentionDirected,
                    confidence: confidence,
                    yaw: yaw,
                    roll: roll,
                    timestamp: frameTimestamp
                )
            )
        }

        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .leftMirrored)
        try? handler.perform([request])
    }
}
