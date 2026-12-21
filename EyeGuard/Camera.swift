import SwiftUI
import AVFoundation
import Vision

struct Reading {
    var width = 0.0
    var count = 0
    var light = 0.0
    var roll = 0.0
    var pitch = 0.0
    var eyes: Double?
    var error: String?
}

final class Camera: NSObject, ObservableObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "EyeGuardian.capture")
    @Published private(set) var reading = Reading()
    private var previous: Candidate?
    private var lastSeen = 0.0
    private var lastFrame = 0.0
    private var blink = false
    private var optimized = false
    private var running = false
    private var generation = 0

    func configure(active: Bool, blink: Bool, optimized: Bool) {
        generation += 1
        let token = generation
        reading = Reading()
        queue.async {
            self.running = false
            self.previous = nil
            if !active {
                if self.session.isRunning { self.session.stopRunning() }
                return
            }
            self.blink = blink
            self.optimized = optimized
            self.start(token)
        }
    }

    private func start(_ token: Int) {
        guard AVCaptureDevice.authorizationStatus(for: .video) == .authorized else {
            publish(Reading(error: "Allow camera access in iPhone Settings, then try again."), token)
            return
        }
        if session.inputs.isEmpty {
            guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
                  let input = try? AVCaptureDeviceInput(device: device), session.canAddInput(input) else {
                publish(Reading(error: "Front camera unavailable. Try a physical iPhone."), token)
                return
            }
            let output = AVCaptureVideoDataOutput()
            output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange]
            output.alwaysDiscardsLateVideoFrames = true
            output.setSampleBufferDelegate(self, queue: queue)
            session.beginConfiguration()
            if session.canSetSessionPreset(.vga640x480) { session.sessionPreset = .vga640x480 }
            session.addInput(input)
            guard session.canAddOutput(output) else {
                session.removeInput(input)
                session.commitConfiguration()
                publish(Reading(error: "Camera output unavailable."), token)
                return
            }
            session.addOutput(output)
            if let connection = output.connection(with: .video), connection.isVideoRotationAngleSupported(90) {
                connection.videoRotationAngle = 90
            }
            session.commitConfiguration()
        }
        streamToken = token
        if !session.isRunning { session.startRunning() }
        running = session.isRunning
        if !running { publish(Reading(error: "Camera interrupted. Stop and restart Distance Lab."), token) }
    }

    private var streamToken = 0
    private func publish(_ result: Reading, _ token: Int) {
        DispatchQueue.main.async {
            guard token == self.generation else { return }
            self.reading = result
        }
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        let now = ProcessInfo.processInfo.systemUptime
        guard running, now - lastFrame >= (optimized && now - lastSeen > 1 ? 0.4 : (blink ? 0.055 : 0.18)),
              let buffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        lastFrame = now
        let light = luminance(buffer)
        let request: VNDetectFaceRectanglesRequest = VNDetectFaceRectanglesRequest()
        let handler = VNImageRequestHandler(cvPixelBuffer: buffer, orientation: .up, options: [:])
        do {
            try handler.perform([request])
            let faces = request.results ?? []
            if now - lastSeen > 1 { previous = nil }
            func candidate(_ face: VNFaceObservation) -> Candidate {
                let b = face.boundingBox
                return Candidate(x: Double(b.midX), y: Double(b.midY), width: Double(b.width))
            }
            guard let viewer = faces.max(by: {
                candidate($0).score(previous: previous) < candidate($1).score(previous: previous)
            }) else {
                publish(Reading(light: light), streamToken)
                return
            }
            previous = candidate(viewer)
            lastSeen = now
            var result = Reading(width: Double(viewer.boundingBox.width), count: faces.count, light: light,
                                 roll: (viewer.roll?.doubleValue ?? 0) * 180 / .pi,
                                 pitch: (viewer.pitch?.doubleValue ?? 0) * 180 / .pi)
            if blink {
                let landmarks = VNDetectFaceLandmarksRequest()
                landmarks.inputFaceObservations = [viewer]
                try? handler.perform([landmarks])
                if let points = landmarks.results?.first?.landmarks,
                   let left = aspect(points.leftEye), let right = aspect(points.rightEye) {
                    result.eyes = max(left, right)
                }
            }
            publish(result, streamToken)
        } catch {
            publish(Reading(error: "Unable to analyze the camera image."), streamToken)
        }
    }

    private func aspect(_ region: VNFaceLandmarkRegion2D?) -> Double? {
        guard let pts = region?.normalizedPoints, pts.count >= 5 else { return nil }
        let x = pts.map { $0.x }, y = pts.map { $0.y }
        let width = (x.max() ?? 0) - (x.min() ?? 0)
        guard width > 0 else { return nil }
        return Double(((y.max() ?? 0) - (y.min() ?? 0)) / width)
    }

    private func luminance(_ buffer: CVPixelBuffer) -> Double {
        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        guard let pixels = CVPixelBufferGetBaseAddressOfPlane(buffer, 0)?.assumingMemoryBound(to: UInt8.self) else { return 0 }
        let strideY = CVPixelBufferGetBytesPerRowOfPlane(buffer, 0)
        var sum = 0, count = 0
        for y in stride(from: 0, to: CVPixelBufferGetHeightOfPlane(buffer, 0), by: 20) {
            for x in stride(from: 0, to: CVPixelBufferGetWidthOfPlane(buffer, 0), by: 20) {
                sum += Int(pixels[y * strideY + x])
                count += 1
            }
        }
        return Double(sum) / Double(max(1, count))
    }
}

final class Preview: UIView {
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
}

struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession
    func makeUIView(context: Context) -> Preview {
        let view = Preview()
        if let layer = view.layer as? AVCaptureVideoPreviewLayer {
            layer.session = session
            layer.videoGravity = .resizeAspectFill
        }
        return view
    }
    func updateUIView(_ view: Preview, context: Context) {}
}
