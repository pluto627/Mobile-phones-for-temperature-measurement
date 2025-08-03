import AVFoundation
import CoreImage
import SwiftUI
import Vision

class HeartRateDetector: NSObject, ObservableObject {
    @Published var heartRate: Int = 0
    @Published var isDetecting = false
    @Published var isUsingFrontCamera = true
    @Published var cameraPermissionStatus: AVAuthorizationStatus = .notDetermined
    @Published var faceDetected = false
    @Published var captureSessionReady = false // 新增：通知预览视图session是否准备好
    @Published var isPreviewActive = false // 新增：摄像头预览状态
    
    // 暴露captureSession供CameraPreviewView使用
    var captureSession: AVCaptureSession? {
        return _captureSession
    }
    
    private var _captureSession: AVCaptureSession?
    private var videoDataOutput: AVCaptureVideoDataOutput?
    private let videoDataOutputQueue = DispatchQueue(label: "videoDataOutputQueue")
    private let sessionQueue = DispatchQueue(label: "sessionQueue")
    
    private var rgbValues: [Double] = []
    private var timestamps: [CFTimeInterval] = []
    private let maxSamples = 300 // 5秒的数据 (60fps)
    
    // 面部检测相关
    private var faceDetectionRequest: VNDetectFaceRectanglesRequest?
    private var currentFaceRect: CGRect?
    
    override init() {
        super.init()
        setupFaceDetection()
        checkCameraPermission()
    }
    
    // 新增：启动摄像头预览（不开始心率检测）
    func startPreview() {
        guard cameraPermissionStatus == .authorized else {
            checkCameraPermission()
            return
        }
        
        guard !isPreviewActive else { return }
        
        print("📹 启动摄像头预览...")
        DispatchQueue.main.async {
            self.isPreviewActive = true
            self.captureSessionReady = false
        }
        
        sessionQueue.async {
            self.setupCaptureSession()
        }
    }
    
    // 新增：停止摄像头预览
    func stopPreview() {
        print("⏸️ 停止摄像头预览...")
        DispatchQueue.main.async {
            self.isPreviewActive = false
            self.isDetecting = false
            self.faceDetected = false
            self.captureSessionReady = false
        }
        
        sessionQueue.async {
            self._captureSession?.stopRunning()
            self._captureSession = nil
        }
        
        rgbValues.removeAll()
        timestamps.removeAll()
        currentFaceRect = nil
        
        DispatchQueue.main.async {
            self.heartRate = 0
        }
    }
    
    private func setupFaceDetection() {
        faceDetectionRequest = VNDetectFaceRectanglesRequest { [weak self] request, error in
            guard let self = self else { return }
            
            if let error = error {
                print("面部检测错误: \(error.localizedDescription)")
                DispatchQueue.main.async {
                    self.faceDetected = false
                    self.currentFaceRect = nil
                }
                return
            }
            
            guard let observations = request.results as? [VNFaceObservation] else {
                DispatchQueue.main.async {
                    self.faceDetected = false
                    self.currentFaceRect = nil
                }
                return
            }
            
            if let firstFace = observations.first {
                DispatchQueue.main.async {
                    self.faceDetected = true
                    self.currentFaceRect = firstFace.boundingBox
                }
            } else {
                DispatchQueue.main.async {
                    self.faceDetected = false
                    self.currentFaceRect = nil
                }
            }
        }
    }
    
    func checkCameraPermission() {
        cameraPermissionStatus = AVCaptureDevice.authorizationStatus(for: .video)
        
        if cameraPermissionStatus == .notDetermined {
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    self.cameraPermissionStatus = granted ? .authorized : .denied
                }
            }
        }
    }
    
    func startDetection() {
        guard cameraPermissionStatus == .authorized else {
            checkCameraPermission()
            return
        }
        
        print("🎬 开始心率检测...")
        DispatchQueue.main.async {
            self.isDetecting = true
        }
        
        // 如果预览还没启动，先启动预览
        if !isPreviewActive {
            startPreview()
        }
        
        // 清空之前的数据
        rgbValues.removeAll()
        timestamps.removeAll()
    }
    
    func stopDetection() {
        print("⏹️ 停止心率检测...")
        DispatchQueue.main.async {
            self.isDetecting = false
            self.heartRate = 0
        }
        
        // 清空检测数据
        rgbValues.removeAll()
        timestamps.removeAll()
        
        // 注意：这里不停止摄像头预览，让用户可以持续看到自己
    }
    
    func switchCamera() {
        print("🔄 切换摄像头...")
        DispatchQueue.main.async {
            self.isUsingFrontCamera.toggle()
            self.captureSessionReady = false
        }
        
        if isPreviewActive {
            sessionQueue.async {
                self._captureSession?.stopRunning()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    self.sessionQueue.async {
                        self.setupCaptureSession()
                    }
                }
            }
        }
    }
    
    private func setupCaptureSession() {
        print("🔧 设置摄像头会话...")
        
        // 停止旧会话
        _captureSession?.stopRunning()
        
        let session = AVCaptureSession()
        session.sessionPreset = .medium
        
        guard let captureDevice = AVCaptureDevice.default(
            .builtInWideAngleCamera,
            for: .video,
            position: isUsingFrontCamera ? .front : .back
        ) else {
            print("❌ 无法获取摄像头")
            return
        }
        
        print("📷 找到摄像头设备: \(captureDevice.localizedName)")
        
        do {
            // 移除所有旧的输入和输出
            session.inputs.forEach { session.removeInput($0) }
            session.outputs.forEach { session.removeOutput($0) }
            
            let input = try AVCaptureDeviceInput(device: captureDevice)
            
            if session.canAddInput(input) {
                session.addInput(input)
                print("✅ 成功添加摄像头输入")
            } else {
                print("❌ 无法添加摄像头输入")
                return
            }
            
            let videoOutput = AVCaptureVideoDataOutput()
            videoOutput.setSampleBufferDelegate(self, queue: videoDataOutputQueue)
            videoOutput.videoSettings = [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
            ]
            
            if session.canAddOutput(videoOutput) {
                session.addOutput(videoOutput)
                print("✅ 成功添加视频输出")
            } else {
                print("❌ 无法添加视频输出")
                return
            }
            
            // 设置连接
            if let connection = videoOutput.connection(with: .video) {
                connection.isEnabled = true
                print("✅ 视频连接已启用")
            }
            
            self.videoDataOutput = videoOutput
            
            // 启动会话
            session.startRunning()
            print("🚀 摄像头会话启动成功，正在运行: \(session.isRunning)")
            
            // 在主线程更新会话并通知预览视图
            DispatchQueue.main.async {
                self._captureSession = session
                // 只有在session真正改变时才更新状态，避免不必要的重绘
                if !self.captureSessionReady {
                    self.captureSessionReady = true // 通知预览视图session已准备好
                    print("📺 在主线程设置捕获会话并通知预览视图")
                }
            }
            
        } catch {
            print("❌ 设置摄像头失败: \(error.localizedDescription)")
        }
    }
}

extension HeartRateDetector: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        
        // 始终执行面部检测（不论是否在进行心率检测）
        if rgbValues.count % 10 == 0 { // 每10帧检测一次面部
            performFaceDetection(on: pixelBuffer)
        }
        
        // 只有在心率检测模式下才收集心率数据
        if isDetecting {
            // 每30帧打印一次调试信息
            if rgbValues.count % 30 == 0 {
                print("📹 接收到视频帧 - 心率检测模式")
            }
            
            let timestamp = CACurrentMediaTime()
            let avgRGB = calculateFaceAverageRGB(from: pixelBuffer)
            
            // 只有在检测到面部时才收集数据
            guard faceDetected, avgRGB > 0 else { return }
            
            DispatchQueue.main.async {
                self.rgbValues.append(avgRGB)
                self.timestamps.append(timestamp)
                
                // 保持最大样本数
                if self.rgbValues.count > self.maxSamples {
                    self.rgbValues.removeFirst()
                    self.timestamps.removeFirst()
                }
                
                // 有足够数据时计算心率
                if self.rgbValues.count >= 150 { // 至少2.5秒的数据
                    self.calculateHeartRate()
                }
            }
        }
    }
    
    private func performFaceDetection(on pixelBuffer: CVPixelBuffer) {
        guard let faceDetectionRequest = faceDetectionRequest else { return }
        
        let imageRequestHandler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, options: [:])
        
        do {
            try imageRequestHandler.perform([faceDetectionRequest])
        } catch {
            // 减少错误日志的频率，避免控制台刷屏
            if rgbValues.count % 60 == 0 { // 每60帧打印一次错误
                print("面部检测失败: \(error.localizedDescription)")
            }
        }
    }
    
    private func calculateFaceAverageRGB(from pixelBuffer: CVPixelBuffer) -> Double {
        CVPixelBufferLockBaseAddress(pixelBuffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly) }
        
        let width = CVPixelBufferGetWidth(pixelBuffer)
        let height = CVPixelBufferGetHeight(pixelBuffer)
        let bytesPerRow = CVPixelBufferGetBytesPerRow(pixelBuffer)
        
        guard let baseAddress = CVPixelBufferGetBaseAddress(pixelBuffer) else { return 0 }
        
        let buffer = baseAddress.assumingMemoryBound(to: UInt8.self)
        
        var totalRed: Double = 0
        var totalGreen: Double = 0
        var totalBlue: Double = 0
        var pixelCount = 0
        
        // 如果检测到面部，使用面部区域；否则使用中心区域
        let analysisRect: CGRect
        if let faceRect = currentFaceRect {
            // Vision框架返回的坐标是标准化的（0-1），需要转换为像素坐标
            // 注意：Vision的坐标原点在左下角，需要翻转Y坐标
            let x = Int(faceRect.origin.x * Double(width))
            let y = Int((1.0 - faceRect.origin.y - faceRect.height) * Double(height))
            let w = Int(faceRect.width * Double(width))
            let h = Int(faceRect.height * Double(height))
            
            analysisRect = CGRect(x: x, y: y, width: w, height: h)
        } else {
            // 如果没有检测到面部，使用屏幕中心区域
            let centerX = width / 2
            let centerY = height / 2
            let regionSize = min(width, height) / 3
            
            analysisRect = CGRect(
                x: centerX - regionSize / 2,
                y: centerY - regionSize / 2,
                width: regionSize,
                height: regionSize
            )
        }
        
        let startX = max(0, Int(analysisRect.minX))
        let endX = min(width, Int(analysisRect.maxX))
        let startY = max(0, Int(analysisRect.minY))
        let endY = min(height, Int(analysisRect.maxY))
        
        // 重点分析前额和面颊区域（血管较多的区域）
        for y in startY..<endY {
            for x in startX..<endX {
                let pixelIndex = y * bytesPerRow + x * 4
                
                // BGRA格式
                let blue = buffer[pixelIndex]
                let green = buffer[pixelIndex + 1]
                let red = buffer[pixelIndex + 2]
                
                // 使用绿色通道，因为它对血液变化最敏感
                totalGreen += Double(green)
                totalRed += Double(red)
                totalBlue += Double(blue)
                pixelCount += 1
            }
        }
        
        guard pixelCount > 0 else { return 0 }
        
        // 主要使用绿色通道进行心率检测
        let avgGreen = totalGreen / Double(pixelCount)
        
        // 可以组合RGB通道来提高准确性
        let avgRed = totalRed / Double(pixelCount)
        let avgBlue = totalBlue / Double(pixelCount)
        
        // 使用加权平均，绿色通道权重最高
        return avgGreen * 0.6 + avgRed * 0.3 + avgBlue * 0.1
    }
    
    private func calculateHeartRate() {
        guard rgbValues.count >= 150, timestamps.count == rgbValues.count else { return }
        
        // 应用带通滤波器，适合心率频率范围 (0.8-3.0 Hz, 即 48-180 BPM)
        let filteredValues = applyBandpassFilter(to: rgbValues)
        
        // 计算FFT找到主频率
        let sampleRate = Double(rgbValues.count) / (timestamps.last! - timestamps.first!)
        let heartRateValue = findDominantFrequency(in: filteredValues, sampleRate: sampleRate)
        
        // 合理的心率范围：50-180 BPM
        if heartRateValue >= 50 && heartRateValue <= 180 {
            self.heartRate = Int(heartRateValue)
        }
    }
    
    private func applyBandpassFilter(to values: [Double]) -> [Double] {
        // 改进的滤波器，更适合面部PPG信号
        let windowSize = 7
        var filtered: [Double] = []
        
        // 首先应用移动平均滤波器
        for i in 0..<values.count {
            let start = max(0, i - windowSize / 2)
            let end = min(values.count, i + windowSize / 2 + 1)
            let sum = values[start..<end].reduce(0, +)
            filtered.append(sum / Double(end - start))
        }
        
        // 然后应用高通滤波器去除低频噪声
        var highPassFiltered: [Double] = []
        let alpha = 0.9 // 高通滤波器参数
        var prevInput = filtered[0]
        var prevOutput = 0.0
        
        for value in filtered {
            let output = alpha * (prevOutput + value - prevInput)
            highPassFiltered.append(output)
            prevInput = value
            prevOutput = output
        }
        
        return highPassFiltered
    }
    
    private func findDominantFrequency(in values: [Double], sampleRate: Double) -> Double {
        // 改进的频率分析 - 更适合面部PPG信号
        guard values.count >= 100 else { return 0 }
        
        // 计算信号的平均值并去除DC分量
        let mean = values.reduce(0, +) / Double(values.count)
        let acValues = values.map { $0 - mean }
        
        // 寻找峰值，使用自适应阈值
        let stdDev = sqrt(acValues.map { $0 * $0 }.reduce(0, +) / Double(acValues.count))
        let threshold = stdDev * 0.3 // 自适应阈值
        
        var peaks: [Int] = []
        
        for i in 2..<(acValues.count - 2) {
            if acValues[i] > threshold &&
               acValues[i] > acValues[i-1] &&
               acValues[i] > acValues[i+1] &&
               acValues[i] > acValues[i-2] &&
               acValues[i] > acValues[i+2] {
                peaks.append(i)
            }
        }
        
        guard peaks.count >= 4 else { return 0 }
        
        // 计算峰值间隔
        var intervals: [Double] = []
        for i in 1..<peaks.count {
            let interval = Double(peaks[i] - peaks[i-1]) / sampleRate
            // 只考虑合理的心率间隔 (0.33-1.2秒，对应50-180 BPM)
            if interval > 0.33 && interval < 1.2 {
                intervals.append(interval)
            }
        }
        
        guard !intervals.isEmpty else { return 0 }
        
        // 使用中位数而不是平均值，更稳定
        let sortedIntervals = intervals.sorted()
        let medianInterval: Double
        if sortedIntervals.count % 2 == 0 {
            medianInterval = (sortedIntervals[sortedIntervals.count/2 - 1] + sortedIntervals[sortedIntervals.count/2]) / 2
        } else {
            medianInterval = sortedIntervals[sortedIntervals.count/2]
        }
        
        let frequency = 1.0 / medianInterval // Hz
        let bpm = frequency * 60.0 // 转换为每分钟
        
        return bpm
    }
} 