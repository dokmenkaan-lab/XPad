import Metal
import QuartzCore
import SwiftUI
import UIKit

/// Native `CAMetalLayer`-backed view hosting either Original Xbox (MoltenVK) or Xbox 360 (Metal) output.
final class XPadMetalHostView: UIView {
    override class var layerClass: AnyClass {
        CAMetalLayer.self
    }

    var metalLayer: CAMetalLayer {
        guard let layer = self.layer as? CAMetalLayer else {
            fatalError("XPadMetalHostView layer is not CAMetalLayer")
        }
        return layer
    }

    var onGeometryChanged: ((CGSize, CGFloat, CAMetalLayer) -> Void)?
    var targetFPS: Int = 60 {
        didSet { updateDisplayLinkRate() }
    }

    private var displayLink: CADisplayLink?
    private var frameCount: Int = 0
    private var lastSampleTime: CFTimeInterval = 0
    var onFPSUpdate: ((Double) -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        configure()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        configure()
    }

    private func configure() {
        backgroundColor = .black
        isOpaque = true
        contentMode = .scaleToFill
        metalLayer.device = MTLCreateSystemDefaultDevice()
        metalLayer.pixelFormat = .bgra8Unorm
        metalLayer.framebufferOnly = true
        metalLayer.isOpaque = true
        metalLayer.contentsGravity = .resizeAspect
        startDisplayLink()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let scale = window?.screen.nativeScale ?? UIScreen.main.nativeScale
        metalLayer.contentsScale = scale
        let drawable = CGSize(width: max(1, bounds.width * scale), height: max(1, bounds.height * scale))
        metalLayer.drawableSize = drawable
        onGeometryChanged?(bounds.size, scale, metalLayer)
    }

    private func startDisplayLink() {
        displayLink?.invalidate()
        let link = CADisplayLink(target: self, selector: #selector(handleTick(_:)))
        link.add(to: .main, forMode: .common)
        displayLink = link
        updateDisplayLinkRate()
    }

    private func updateDisplayLinkRate() {
        let maxFPS = Float(max(60, min(120, targetFPS)))
        displayLink?.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: maxFPS, preferred: maxFPS)
    }

    @objc private func handleTick(_ link: CADisplayLink) {
        frameCount += 1
        if lastSampleTime == 0 {
            lastSampleTime = link.timestamp
            return
        }
        let elapsed = link.timestamp - lastSampleTime
        if elapsed >= 0.5 {
            let fps = Double(frameCount) / elapsed
            frameCount = 0
            lastSampleTime = link.timestamp
            onFPSUpdate?(fps)
        }
    }

    deinit {
        displayLink?.invalidate()
    }
}

struct MetalGameSurfaceView: UIViewRepresentable {
    var aspectFill: Bool = false
    var targetFPS: Int = 60
    var onViewReady: ((XPadMetalHostView) -> Void)?
    var onGeometryChanged: ((CGSize, CGFloat, CAMetalLayer) -> Void)?
    var onFPSUpdate: ((Double) -> Void)?

    func makeUIView(context: Context) -> XPadMetalHostView {
        let view = XPadMetalHostView()
        view.targetFPS = targetFPS
        view.metalLayer.contentsGravity = aspectFill ? .resizeAspectFill : .resizeAspect
        view.onGeometryChanged = onGeometryChanged
        view.onFPSUpdate = onFPSUpdate
        DispatchQueue.main.async {
            onViewReady?(view)
        }
        return view
    }

    func updateUIView(_ uiView: XPadMetalHostView, context: Context) {
        uiView.targetFPS = targetFPS
        uiView.metalLayer.contentsGravity = aspectFill ? .resizeAspectFill : .resizeAspect
        uiView.onGeometryChanged = onGeometryChanged
        uiView.onFPSUpdate = onFPSUpdate
    }
}
