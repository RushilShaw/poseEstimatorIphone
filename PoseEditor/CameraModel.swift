//
//  CameraModel.swift
//  PoseEditor
//
//  Created by Rushil Shah on 11/1/25.
//


import Foundation
import AVFoundation
import Vision
import UIKit
import Combine
import SwiftUI

final class CameraModel: NSObject, ObservableObject {
    // Published joint points in view coordinates
    @Published var jointPoints: [VNHumanBodyPoseObservation.JointName: CGPoint] = [:]
    @Published var isRunning: Bool = false
    
    // preview layer is used to convert normalized points -> view points
    var previewLayer: AVCaptureVideoPreviewLayer?
    
    private let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "camera.session.queue")
    
    // Vision request
    private var poseRequest = VNDetectHumanBodyPoseRequest()
    
    // Hold mapping of Vision joint names to simpler labels (we'll use VN keys)
    static let limbConnections: [(VNHumanBodyPoseObservation.JointName, VNHumanBodyPoseObservation.JointName)] = [
        (.neck, .root),
        (.root, .leftHip),
        (.root, .rightHip),
        (.leftHip, .leftKnee),
        (.leftKnee, .leftAnkle),
        (.rightHip, .rightKnee),
        (.rightKnee, .rightAnkle),
        (.neck, .leftShoulder),
        (.leftShoulder, .leftElbow),
        (.leftElbow, .leftWrist),
        (.neck, .rightShoulder),
        (.rightShoulder, .rightElbow),
        (.rightElbow, .rightWrist),
        (.leftShoulder, .leftHip),
        (.rightShoulder, .rightHip)
    ]
    
    override init() {
        super.init()
        configureSession()
    }
    
    func start() {
        sessionQueue.async {
            if !self.session.isRunning {
                self.session.startRunning()
                DispatchQueue.main.async { self.isRunning = true }
            }
        }
    }
    
    func stop() {
        sessionQueue.async {
            if self.session.isRunning {
                self.session.stopRunning()
                DispatchQueue.main.async { self.isRunning = false }
            }
        }
    }
    
    private func configureSession() {
        session.beginConfiguration()
        session.sessionPreset = .high
        
        // Add video device
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front) ?? AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
            session.commitConfiguration()
            return
        }
        
        guard let deviceInput = try? AVCaptureDeviceInput(device: device) else {
            session.commitConfiguration()
            return
        }
        
        if session.canAddInput(deviceInput) {
            session.addInput(deviceInput)
        }
        
        // Video output
        let output = AVCaptureVideoDataOutput()
        output.videoSettings = [
            (kCVPixelBufferPixelFormatTypeKey as String): kCVPixelFormatType_32BGRA
        ]
        output.alwaysDiscardsLateVideoFrames = true
        let queue = DispatchQueue(label: "video.data.output.queue")
        output.setSampleBufferDelegate(self, queue: queue)
        if session.canAddOutput(output) {
            session.addOutput(output)
        }
        
        // Set orientation on the connection if needed
        if let connection = output.connection(with: .video), connection.isVideoOrientationSupported {
            connection.videoOrientation = .portrait
        }
        
        session.commitConfiguration()
    }
    
    // Provide the preview layer to the UI wrapper
    func makePreviewLayer() -> AVCaptureVideoPreviewLayer {
        let layer = AVCaptureVideoPreviewLayer(session: session)
        layer.videoGravity = .resizeAspectFill
        self.previewLayer = layer
        return layer
    }
    
    private func processObservation(_ observation: VNHumanBodyPoseObservation) {
        // Get recognized points for all joints
        guard let allPoints = try? observation.recognizedPoints(.all) else { return }
        var newPoints: [VNHumanBodyPoseObservation.JointName: CGPoint] = [:]
        
        for (jointName, point) in allPoints {
            // Only include points with decent confidence
            guard point.confidence > 0.2 else { continue }
            // Vision returns normalized points in image coordinates (0..1) with origin bottom-left.
            let normalized = CGPoint(x: CGFloat(point.x), y: CGFloat(point.y))
            // Convert to preview layer coordinates (UIView coordinate space) if previewLayer available
            if let preview = previewLayer {
                // convert from Vision/Capture (0..1) -> capture device point: x same, y flipped
                let cameraPoint = CGPoint(x: normalized.x, y: 1 - normalized.y)
                let converted = preview.layerPointConverted(fromCaptureDevicePoint: cameraPoint)
                // preview's coordinates are in layer coordinate space. We'll convert to flipped SwiftUI coordinate (same values are fine).
                newPoints[jointName] = converted
            } else {
                // fallback: convert to view coords by flipping y (assume full-screen size unknown here)
                newPoints[jointName] = CGPoint(x: normalized.x, y: 1 - normalized.y)
            }
        }
        
        DispatchQueue.main.async {
            self.jointPoints = newPoints
        }
    }
}

extension CameraModel: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput,
                       didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        
        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .up, options: [:])
        do {
            try handler.perform([poseRequest])
            if let results = poseRequest.results, let best = results.first {
                processObservation(best)
            } else {
                DispatchQueue.main.async { self.jointPoints.removeAll() }
            }
        } catch {
            // handle error
            // print("Vision error: \(error)")
        }
    }
}
