//
//  CameraPreviewView.swift
//  PoseEditor
//
//  Created by Rushil Shah on 11/1/25.
//


import SwiftUI
import UIKit
import AVFoundation

struct CameraPreviewView: UIViewControllerRepresentable {
    @ObservedObject var camera: CameraModel
    
    func makeUIViewController(context: Context) -> CameraPreviewViewController {
        let vc = CameraPreviewViewController()
        vc.cameraModel = camera
        return vc
    }
    
    func updateUIViewController(_ uiViewController: CameraPreviewViewController, context: Context) {
        // nothing to do
    }
}

final class CameraPreviewViewController: UIViewController {
    var cameraModel: CameraModel?
    private var previewLayer: AVCaptureVideoPreviewLayer?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        setupPreview()
    }
    
    private func setupPreview() {
        guard let camera = cameraModel else { return }
        // If preview already set and same layer, update frame
        if let layer = previewLayer {
            layer.frame = view.bounds
            camera.previewLayer = layer
            return
        }
        
        let layer = camera.makePreviewLayer()
        layer.frame = view.bounds
        view.layer.insertSublayer(layer, at: 0)
        previewLayer = layer
        camera.previewLayer = layer
    }
}
