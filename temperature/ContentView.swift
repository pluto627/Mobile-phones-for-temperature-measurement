//
//  ContentView.swift
//  temperature
//
//  Created by pluto guo on 7/29/25.
//

import SwiftUI
import AVFoundation

struct ContentView: View {
    @StateObject private var heartRateDetector = HeartRateDetector()
    @State private var showingPermissionAlert = false
    @State private var showingUserGuide = false
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // 背景渐变
                LinearGradient(
                    gradient: Gradient(colors: [Color.red.opacity(0.1), Color.pink.opacity(0.2)]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                VStack(spacing: 25) {
                    // 标题和使用说明在同一行
                    HStack {
                        // 爱心图标
                        Image(systemName: "heart.fill")
                            .font(.system(size: 35))
                            .foregroundColor(.red)
                            .symbolEffect(.pulse, options: .repeating) // 持续心跳动画
                        
                        Spacer()
                        
                        // 使用说明按钮
                        Button(action: {
                            showingUserGuide = true
                        }) {
                            HStack(spacing: 5) {
                                Image(systemName: "info.circle")
                                    .font(.system(size: 16))
                                Text("使用说明")
                                    .font(.caption)
                            }
                        }
                        .foregroundColor(.blue)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.blue.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 15))
                    }
                    .padding(.horizontal)
                    .padding(.top, 10)
                    
                    // 主标题
                    Text("面部心率監測")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)
                    
                    // 摄像头预览区域
                    ZStack {
                        if heartRateDetector.cameraPermissionStatus == .authorized {
                            CameraPreviewView(heartRateDetector: heartRateDetector)
                                .frame(width: geometry.size.width * 0.8, height: geometry.size.width * 0.8)
                                .clipShape(RoundedRectangle(cornerRadius: 20))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 20)
                                        .stroke(heartRateDetector.faceDetected ? Color.green : Color.red.opacity(0.5), lineWidth: 3)
                                )
                        } else {
                            // 权限提示视图
                            VStack(spacing: 20) {
                                Image(systemName: "camera.fill")
                                    .font(.system(size: 60))
                                    .foregroundColor(.gray)
                                
                                Text("需要摄像头权限")
                                    .font(.headline)
                                    .foregroundColor(.primary)
                                
                                Text("请在设置中允许访问摄像头以检测您的面部心率")
                                    .font(.body)
                                    .foregroundColor(.secondary)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal)
                                
                                Button("请求权限") {
                                    heartRateDetector.checkCameraPermission()
                                }
                                .buttonStyle(.borderedProminent)
                            }
                            .frame(width: geometry.size.width * 0.8, height: geometry.size.width * 0.8)
                            .background(Color.gray.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                            .overlay(
                                RoundedRectangle(cornerRadius: 20)
                                    .stroke(Color.gray.opacity(0.3), lineWidth: 2)
                            )
                        }
                    }
                    
                    // 心率显示区域 - 新布局
                    HStack(spacing: 20) {
                        // 左侧：心率显示
                        VStack(spacing: 15) {
                            Text("当前心率")
                                .font(.headline)
                                .foregroundColor(.secondary)
                            
                            HStack(alignment: .bottom, spacing: 5) {
                                Text("\(heartRateDetector.heartRate)")
                                    .font(.system(size: 50, weight: .bold, design: .rounded))
                                    .foregroundColor(.red)
                                    .contentTransition(.numericText())
                                
                                Text("BPM")
                                    .font(.title3)
                                    .foregroundColor(.secondary)
                                    .offset(y: -6)
                            }
                            
                            // 心率状态指示
                            if heartRateDetector.heartRate > 0 {
                                HStack(spacing: 5) {
                                    Image(systemName: "heart.fill")
                                        .foregroundColor(.red)
                                        .symbolEffect(.pulse, options: .repeating)
                                    
                                    Text(heartRateStatus)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.white.opacity(0.8))
                        .clipShape(RoundedRectangle(cornerRadius: 15))
                        .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
                        
                        // 右侧：检测状态显示
                        VStack(spacing: 12) {
                            // 面部检测状态
                            VStack(spacing: 8) {
                                Image(systemName: heartRateDetector.faceDetected ? "person.crop.circle.fill" : "person.crop.circle")
                                    .font(.title)
                                    .foregroundColor(heartRateDetector.faceDetected ? .green : .orange)
                                
                                Text(heartRateDetector.faceDetected ? "面部已检测" : "正在检测面部...")
                                    .font(.caption)
                                    .foregroundColor(heartRateDetector.faceDetected ? .green : .orange)
                                    .multilineTextAlignment(.center)
                            }
                            
                            if heartRateDetector.isDetecting {
                                // 检测指导文字
                                VStack(spacing: 4) {
                                    Text("请将面部置于")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                    Text("摄像头前方")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                    Text("保持头部稳定")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        .frame(width: 100)
                        .padding()
                        .background(Color.blue.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 15))
                        .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 2)
                    }
                    .padding(.horizontal)
                    
                    // 控制按钮
                    HStack(spacing: 15) {
                        // 开始/停止按钮
                        Button(action: toggleDetection) {
                            HStack(spacing: 8) {
                                Image(systemName: heartRateDetector.isDetecting ? "stop.fill" : "play.fill")
                                Text(heartRateDetector.isDetecting ? "停止检测" : "开始检测")
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(heartRateDetector.isDetecting ? Color.red : Color.green)
                            .foregroundColor(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .disabled(heartRateDetector.cameraPermissionStatus != .authorized || !heartRateDetector.isPreviewActive)
                        
                        // 切换摄像头按钮
                        Button(action: {
                            heartRateDetector.switchCamera()
                        }) {
                            VStack(spacing: 4) {
                                Image(systemName: "camera.rotate.fill")
                                    .font(.title2)
                                Text(heartRateDetector.isUsingFrontCamera ? "前置" : "后置")
                                    .font(.caption)
                            }
                            .frame(width: 80, height: 60)
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .disabled(heartRateDetector.cameraPermissionStatus != .authorized || !heartRateDetector.isPreviewActive)
                        
                        // 预览控制按钮
                        Button(action: {
                            if heartRateDetector.isPreviewActive {
                                heartRateDetector.stopPreview()
                            } else {
                                heartRateDetector.startPreview()
                            }
                        }) {
                            VStack(spacing: 4) {
                                Image(systemName: heartRateDetector.isPreviewActive ? "video.slash.fill" : "video.fill")
                                    .font(.title2)
                                Text(heartRateDetector.isPreviewActive ? "关闭" : "预览")
                                    .font(.caption)
                            }
                            .frame(width: 80, height: 60)
                            .background(heartRateDetector.isPreviewActive ? Color.orange : Color.gray)
                            .foregroundColor(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .disabled(heartRateDetector.cameraPermissionStatus != .authorized)
                    }
                    .padding(.horizontal)
                    
                    Spacer()
                }
                .padding()
            }
        }
        .onAppear {
            heartRateDetector.checkCameraPermission()
            // 自动启动摄像头预览
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                if heartRateDetector.cameraPermissionStatus == .authorized {
                    heartRateDetector.startPreview()
                }
            }
        }
        .alert("权限被拒绝", isPresented: $showingPermissionAlert) {
            Button("设置") {
                if let settingsUrl = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(settingsUrl)
                }
            }
            Button("取消", role: .cancel) { }
        } message: {
            Text("请在设置中允许访问摄像头以使用面部心率检测功能")
        }
        .onChange(of: heartRateDetector.cameraPermissionStatus) { status in
            if status == .denied {
                showingPermissionAlert = true
            } else if status == .authorized {
                // 权限获得后自动启动预览
                heartRateDetector.startPreview()
            }
        }
        .sheet(isPresented: $showingUserGuide) {
            UserGuideView()
        }
    }
    
    private var heartRateStatus: String {
        let rate = heartRateDetector.heartRate
        if rate == 0 {
            return heartRateDetector.faceDetected ? "分析中..." : "检测中..."
        } else if rate < 60 {
            return "心率偏低"
        } else if rate > 100 {
            return "心率偏高"
        } else {
            return "心率正常"
        }
    }
    
    private func toggleDetection() {
        if heartRateDetector.isDetecting {
            heartRateDetector.stopDetection()
        } else {
            heartRateDetector.startDetection()
        }
    }
}

#Preview {
    ContentView()
}
