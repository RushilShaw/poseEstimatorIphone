//
//  PoseOverlayView.swift
//  PoseEditor
//
//  Created by Rushil Shah on 11/1/25.
//


import SwiftUI
import Vision

struct PoseOverlayView: View {
    // joint coordinates are in previewLayer coordinate space (layer points)
    var joints: [VNHumanBodyPoseObservation.JointName: CGPoint]
    var connections: [(VNHumanBodyPoseObservation.JointName, VNHumanBodyPoseObservation.JointName)]
    
    var body: some View {
        GeometryReader { geo in
            Canvas { context, size in
                // map points to the SwiftUI geometry coordinate system.
                // Assume previewLayer frame matches full screen; the points will already be in layer points relative to that frame.
                // But sometimes, layer coordinate origin may differ; this approach tries to align by using the view's global coordinates.
                
                // Convert each joint point from screen (layer) coords into Canvas coords (both are in the same coordinate space in practice).
                var mapped: [VNHumanBodyPoseObservation.JointName: CGPoint] = [:]
                for (name, p) in joints {
                    // p is in layer coordinates (origin top-left). Canvas origin is top-left too.
                    // If you find offsets, you can subtract a detected offset here.
                    mapped[name] = CGPoint(x: p.x, y: p.y)
                }
                
                // Draw limb lines
                for (aName, bName) in connections {
                    if let a = mapped[aName], let b = mapped[bName] {
                        var path = Path()
                        path.move(to: a)
                        path.addLine(to: b)
                        context.stroke(path, with: .color(.white.opacity(0.9)), lineWidth: max(2, size.width * 0.003))
                    }
                }
                
                // Draw red joint circles
                for (_, p) in mapped {
                    let r = max(6, size.width * 0.012)
                    let rect = CGRect(x: p.x - r/2, y: p.y - r/2, width: r, height: r)
                    context.fill(Path(ellipseIn: rect), with: .color(.red))
                    // optional: white border
                    context.stroke(Path(ellipseIn: rect), with: .color(.white), lineWidth: 1)
                }
            }
            .allowsHitTesting(false)
        }
    }
}
