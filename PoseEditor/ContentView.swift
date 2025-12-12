import SwiftUI

struct ContentView: View {
    @StateObject private var camera = CameraModel()
    
    var body: some View {
        ZStack {
            CameraPreviewView(camera: camera) // camera preview (UIViewControllerRepresentable)
                .ignoresSafeArea()
            
            PoseOverlayView(joints: camera.jointPoints, connections: CameraModel.limbConnections)
                .ignoresSafeArea()
            
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Text(camera.isRunning ? "Tracking" : "Stopped")
                        .padding(8)
                        .background(Color.black.opacity(0.5))
                        .foregroundColor(.white)
                        .cornerRadius(8)
                        .padding()
                }
            }
        }
        .onAppear {
            camera.start()
        }
        .onDisappear {
            camera.stop()
        }
    }
}
