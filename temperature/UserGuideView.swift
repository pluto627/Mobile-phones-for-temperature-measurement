//
//  UserGuideView.swift
//  temperature
//
//  Created by pluto guo on 7/29/25.
//

import SwiftUI

struct UserGuideView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 25) {
                    // 标题区域
                    VStack(spacing: 15) {
                        Image(systemName: "heart.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.red)
                            .symbolEffect(.pulse, options: .repeating)
                        
                        Text("面部心率监测")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .foregroundColor(.primary)
                        
                        Text("详细使用指南")
                            .font(.title2)
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 20)
                    
                    // 使用步骤
                    VStack(spacing: 20) {
                        GuideStepView(
                            stepNumber: 1,
                            title: "准备阶段",
                            description: "将面部完全置于摄像头视野中",
                            icon: "camera.viewfinder",
                            color: .blue
                        )
                        
                        GuideStepView(
                            stepNumber: 2,
                            title: "保持稳定",
                            description: "保持头部稳定，避免晃动",
                            icon: "figure.stand",
                            color: .green
                        )
                        
                        GuideStepView(
                            stepNumber: 3,
                            title: "开始检测",
                            description: "点击'开始检测'按钮，等待绿色扫描线出现",
                            icon: "play.circle.fill",
                            color: .orange
                        )
                        
                        GuideStepView(
                            stepNumber: 4,
                            title: "等待结果",
                            description: "等待3-5秒直到显示心率结果",
                            icon: "timer",
                            color: .purple
                        )
                        
                        GuideStepView(
                            stepNumber: 5,
                            title: "环境要求",
                            description: "光线充足的环境下效果更佳",
                            icon: "sun.max.fill",
                            color: .yellow
                        )
                    }
                    
                    // 注意事项
                    VStack(alignment: .leading, spacing: 15) {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                                .font(.title2)
                            
                            Text("注意事项")
                                .font(.headline)
                                .fontWeight(.semibold)
                        }
                        
                        VStack(alignment: .leading, spacing: 10) {
                            NoticeItemView(
                                icon: "camera.fill",
                                text: "请确保摄像头权限已开启"
                            )
                            
                            NoticeItemView(
                                icon: "face.smiling",
                                text: "保持面部正对摄像头"
                            )
                            
                            NoticeItemView(
                                icon: "lightbulb.fill",
                                text: "避免在昏暗环境中使用"
                            )
                            
                            NoticeItemView(
                                icon: "clock.fill",
                                text: "检测过程中请耐心等待"
                            )
                        }
                    }
                    .padding()
                    .background(Color.orange.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 15))
                    
                    // 技术说明
                    VStack(alignment: .leading, spacing: 15) {
                        HStack {
                            Image(systemName: "gear.badge.checkmark")
                                .foregroundColor(.blue)
                                .font(.title2)
                            
                            Text("技术原理")
                                .font(.headline)
                                .fontWeight(.semibold)
                        }
                        
                        Text("本应用使用光电容积脉搏波描记术（PPG）技术，通过分析面部血管中血液流动引起的微小颜色变化来检测心率。该技术无需接触，安全便捷。")
                            .font(.body)
                            .foregroundColor(.secondary)
                            .lineSpacing(4)
                    }
                    .padding()
                    .background(Color.blue.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 15))
                    
                    Spacer(minLength: 30)
                }
                .padding()
            }
            .navigationTitle("使用说明")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") {
                        dismiss()
                    }
                    .fontWeight(.medium)
                }
            }
        }
    }
}

struct GuideStepView: View {
    let stepNumber: Int
    let title: String
    let description: String
    let icon: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 15) {
            // 步骤数字
            ZStack {
                Circle()
                    .fill(color)
                    .frame(width: 40, height: 40)
                
                Text("\(stepNumber)")
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
            }
            
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Image(systemName: icon)
                        .foregroundColor(color)
                        .font(.title3)
                    
                    Text(title)
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(.primary)
                }
                
                Text(description)
                    .font(.body)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            
            Spacer()
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct NoticeItemView: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundColor(.orange)
                .font(.caption)
                .frame(width: 20)
            
            Text(text)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}

#Preview {
    UserGuideView()
}