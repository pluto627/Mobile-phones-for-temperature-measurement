import SwiftUI
import AVFoundation

struct CameraPreviewView: UIViewRepresentable {
    @ObservedObject var heartRateDetector: HeartRateDetector
    
    func makeUIView(context: Context) -> CameraPreviewUIView {
        let view = CameraPreviewUIView()
        view.backgroundColor = UIColor.black
        return view
    }
    
    func updateUIView(_ uiView: CameraPreviewUIView, context: Context) {
        // 只有当captureSession准备好且会话发生变化时才更新
        if heartRateDetector.captureSessionReady {
            // 检查是否需要更新会话（避免重复设置同一个会话）
            if uiView.needsSessionUpdate(heartRateDetector.captureSession) {
                print("🎯 预览视图检测到新的captureSession，开始更新")
                DispatchQueue.main.async {
                    uiView.updateSession(heartRateDetector.captureSession)
                }
            }
        }
        
        // 更新扫描线动画状态 - 只有检测时才显示绿色扫描线
        uiView.updateScanningAnimation(
            showScanning: heartRateDetector.isPreviewActive, 
            isDetecting: heartRateDetector.isDetecting
        )
    }
}

class CameraPreviewUIView: UIView {
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var scanningLineView: UIView?
    private var scanningAnimation: CABasicAnimation?
    private var currentSession: AVCaptureSession? // 跟踪当前会话，避免重复设置
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor.black
        setupScanningLine()
        print("CameraPreviewUIView 初始化")
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        backgroundColor = UIColor.black
        setupScanningLine()
    }
    
    private func setupScanningLine() {
        // 创建扫描线视图
        let scanLine = UIView()
        
        // 设置默认蓝色样式
        scanLine.backgroundColor = UIColor.systemBlue.withAlphaComponent(0.8)  // 蓝色，稍微透明
        scanLine.layer.shadowColor = UIColor.systemBlue.cgColor
        scanLine.layer.shadowOffset = CGSize(width: 0, height: 0)
        scanLine.layer.shadowRadius = 8  // 增加阴影半径
        scanLine.layer.shadowOpacity = 1.0
        scanLine.layer.cornerRadius = 4  // 增加圆角
        
        // 初始状态显示，作为独立功能一直显示
        scanLine.isHidden = false
        
        // 设置更大的尺寸，让扫描线更明显
        scanLine.frame = CGRect(x: 0, y: 0, width: 300, height: 19)  // 增加高度到8px
        
        // 添加到视图
        addSubview(scanLine)
        scanningLineView = scanLine
        
        print("✅ 扫描线视图创建完成 - 初始显示状态（蓝色）")
        
        // 延迟启动动画，确保视图准备好
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            self.ensureScanningAnimation()
        }
    }
    
    // 测试方法：强制显示扫描线（用于调试）
    func testShowScanningLine() {
        guard let scanLine = scanningLineView else { 
            print("❌ 测试失败：扫描线视图不存在")
            return 
        }
        
        print("🧪 测试显示扫描线")
        scanLine.isHidden = false
        bringSubviewToFront(scanLine)
        updateScanningLineStyle(isDetecting: true)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            if self.bounds.height > 0 {
                self.startScanningAnimation()
                print("🧪 测试动画启动成功")
            } else {
                print("🧪 测试失败：bounds未准备好")
            }
        }
    }
    
    // 确保扫描线动画始终运行
    private func ensureScanningAnimation() {
        guard let scanLine = scanningLineView else { return }
        
        scanLine.isHidden = false
        bringSubviewToFront(scanLine)
        
        // 如果没有动画在运行，启动动画
        if scanLine.layer.animation(forKey: "scanningAnimation") == nil && bounds.height > 0 {
            updateScanningLineStyle(isDetecting: false) // 默认蓝色
            startScanningAnimation()
            print("🚀 自动启动蓝色扫描线动画")
        }
    }
    
    // 检查是否需要更新会话
    func needsSessionUpdate(_ session: AVCaptureSession?) -> Bool {
        // 如果当前没有预览层，或者会话发生了变化，才需要更新
        return previewLayer == nil || currentSession !== session
    }
    
    func updateSession(_ session: AVCaptureSession?) {
        print("🔄 更新摄像头会话: \(session != nil ? "存在" : "不存在")")
        
        // 如果会话没有变化，不需要重建预览层
        if currentSession === session && previewLayer != nil {
            print("📺 会话未变化，跳过预览层重建")
            return
        }
        
        // 只有在必要时才移除旧的预览层
        if currentSession !== session {
            if let oldLayer = previewLayer {
                oldLayer.removeFromSuperlayer()
                previewLayer = nil
                print("🗑️ 移除旧预览层")
            }
        }
        
        // 更新当前会话引用
        currentSession = session
        
        // 添加新的预览层
        guard let captureSession = session else {
            print("❌ 捕获会话为空，无法创建预览层")
            currentSession = nil
            return
        }
        
        print("🎬 创建新的预览层...")
        let newPreviewLayer = AVCaptureVideoPreviewLayer(session: captureSession)
        newPreviewLayer.videoGravity = .resizeAspectFill
        
        // 使用CATransaction确保预览层设置不会产生动画效果
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        newPreviewLayer.frame = bounds
        layer.addSublayer(newPreviewLayer)
        CATransaction.commit()
        
        previewLayer = newPreviewLayer
        
        // 摄像头会话设置完成，但不自动启动扫描线
        // 扫描线只在开始检测时才显示
        print("📺 摄像头会话完成，等待用户开始检测")
        
        // 扫描线作为独立功能自动启动（默认蓝色）
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.ensureScanningAnimation()
        }
        
        print("✅ 预览层创建成功，frame: \(bounds)")
        print("📊 捕获会话状态: 正在运行=\(captureSession.isRunning)")
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        
        // 减少日志频率，避免控制台刷屏
        if bounds != .zero {
            print("📐 布局子视图，bounds: \(bounds)")
        }
        
        // 更新预览层frame - 使用CATransaction来避免动画闪烁
        if let layer = previewLayer {
            CATransaction.begin()
            CATransaction.setDisableActions(true) // 禁用隐式动画
            layer.frame = bounds
            CATransaction.commit()
            print("🔧 更新预览层frame: \(bounds)")
        }
        
        // 更新扫描线frame - 与用户设置的高度保持一致
        if let scanLine = scanningLineView {
            let lineHeight: CGFloat = 19 // 与用户设置的高度一致
            let lineWidth = bounds.width - 20  // 两边留边距
            scanLine.frame = CGRect(x: 10, y: 0, width: lineWidth, height: lineHeight)
            
            print("📏 更新扫描线尺寸: width=\(lineWidth), height=\(lineHeight)")
            
            // 确保扫描线在最上层
            bringSubviewToFront(scanLine)
            
            // 扫描线始终可见，如果没有动画就启动动画
            if bounds.height > 0 && scanLine.layer.animation(forKey: "scanningAnimation") == nil {
                startScanningAnimation()
            }
        }
    }
    
    func updateScanningAnimation(showScanning: Bool, isDetecting: Bool) {
        guard let scanLine = scanningLineView else { 
            print("❌ 扫描线视图不存在")
            return 
        }
        
        print("🔄 更新扫描线状态: showScanning=\(showScanning), isDetecting=\(isDetecting)")
        
        // 扫描线始终显示，只改变颜色
        scanLine.isHidden = false
        bringSubviewToFront(scanLine)
        
        // 根据检测状态切换颜色
        updateScanningLineStyle(isDetecting: isDetecting)
        
        // 确保动画始终运行
        if scanLine.layer.animation(forKey: "scanningAnimation") == nil {
            if bounds.height > 0 {
                startScanningAnimation()
            } else {
                // 如果视图尺寸还没准备好，稍后再试
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                    self.startScanningAnimation()
                }
            }
        }
    }
    
    private func updateScanningLineStyle(isDetecting: Bool) {
        guard let scanLine = scanningLineView else { return }
        
        if isDetecting {
            // 检测时：绿色
            scanLine.backgroundColor = UIColor.green.withAlphaComponent(0.9)
            scanLine.layer.shadowColor = UIColor.green.cgColor
            scanLine.layer.shadowOpacity = 1.0
            scanLine.layer.shadowRadius = 8
            print("🟢 切换到绿色扫描线 - 检测模式")
        } else {
            // 预览时：蓝色
            scanLine.backgroundColor = UIColor.systemBlue.withAlphaComponent(0.8)
            scanLine.layer.shadowColor = UIColor.systemBlue.cgColor
            scanLine.layer.shadowOpacity = 1.0
            scanLine.layer.shadowRadius = 8
            print("🔵 切换到蓝色扫描线 - 预览模式")
        }
        
        print("📏 扫描线当前frame: \(scanLine.frame), 可见性: \(!scanLine.isHidden)")
    }
    
    private func startScanningAnimation() {
        guard let scanLine = scanningLineView else { return }
        
        // 停止现有动画
        stopScanningAnimation()
        
        // 确保bounds不为空
        guard bounds.height > 0 else {
            // 如果bounds还没准备好，延迟启动动画
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                self.startScanningAnimation()
            }
            return
        }
        
        // 设置扫描线的移动范围 - 考虑扫描线的高度
        let lineHeight = scanLine.frame.height
        let startY = lineHeight / 2  // 扫描线顶部贴着视图顶部
        let endY = bounds.height - lineHeight / 2  // 扫描线底部贴着视图底部
        
        scanLine.center = CGPoint(x: bounds.midX, y: startY)
        
        print("📍 扫描线初始位置: center=(\(bounds.midX), \(startY)) [顶部贴边]")
        print("📍 扫描线结束位置: center=(\(bounds.midX), \(endY)) [底部贴边]")
        print("📏 扫描线高度: \(lineHeight), 视图高度: \(bounds.height)")
        
        // 创建上下移动动画 - 在视图范围内移动
        let animation = CABasicAnimation(keyPath: "position.y")
        animation.fromValue = startY     // 从视图顶部开始
        animation.toValue = endY         // 到视图底部结束
        animation.duration = 3.0         // 放慢速度，更容易看到
        animation.repeatCount = .infinity
        animation.autoreverses = true
        animation.timingFunction = CAMediaTimingFunction(name: .linear)  // 匀速移动，更明显
        
        scanLine.layer.add(animation, forKey: "scanningAnimation")
        scanningAnimation = animation
        
        print("🔍 启动扫描线动画 - 移动范围: \(startY) 到 \(endY)")
        print("📏 当前bounds: \(bounds), 扫描线尺寸: \(scanLine.frame)")
        print("🎯 扫描线将在视图范围内上下移动")
        print("🟢 扫描线背景色: \(scanLine.backgroundColor?.description ?? "无")")
        print("👁️ 扫描线可见性: \(!scanLine.isHidden)")
    }
    
    private func stopScanningAnimation() {
        scanningLineView?.layer.removeAnimation(forKey: "scanningAnimation")
        scanningAnimation = nil
        print("⏹️ 停止扫描线动画")
    }
}

struct CameraPreviewView_Previews: PreviewProvider {
    static var previews: some View {
        CameraPreviewView(heartRateDetector: HeartRateDetector())
    }
} 
