# 用iPhone 测量心跳 Measure heart rate using an iPhone 

一个基于iOS的体温监测应用，使用相机和心率检测技术来监测用户的身体状况。

## 功能特性

- 📱 **相机预览**: 实时相机预览功能
- ❤️ **心率检测**: 通过相机检测心率变化
- 📊 **体温监测**: 智能体温监测算法
- 📖 **用户指南**: 详细的使用说明
- 🎨 **现代化UI**: 美观的用户界面设计

## 技术栈

- **开发语言**: Swift
- **平台**: iOS
- **框架**: SwiftUI, AVFoundation
- **开发工具**: Xcode

## 项目结构

```
temperature/
├── temperature/
│   ├── Assets.xcassets/          # 应用图标和资源
│   ├── CameraPreviewView.swift   # 相机预览视图
│   ├── ContentView.swift         # 主内容视图
│   ├── HeartRateDetector.swift   # 心率检测器
│   ├── UserGuideView.swift       # 用户指南视图
│   ├── Info.plist               # 应用配置文件
│   └── temperatureApp.swift     # 应用入口
├── temperature.xcodeproj/        # Xcode项目文件
├── temperatureTests/             # 单元测试
└── temperatureUITests/           # UI测试
```

## 安装和运行

1. 克隆项目到本地
2. 使用Xcode打开 `temperature.xcodeproj`
3. 选择目标设备或模拟器
4. 点击运行按钮或按 `Cmd+R`

## 使用说明

1. 启动应用后，允许相机权限
2. 将手指放在相机镜头上进行心率检测
3. 查看实时监测数据
4. 参考用户指南了解更多功能

## 注意事项

- 需要相机权限才能正常使用
- 建议在光线充足的环境下使用
- 保持手指稳定以获得更准确的检测结果

## 安全说明

⚠️ **重要安全提醒**：
- 请确保不要将API密钥、密码等敏感信息直接硬编码在代码中
- 使用环境变量或安全的配置文件来存储敏感信息
- 参考 `config.example.json` 文件作为配置模板
- 如果意外提交了敏感信息，请立即更改相关密钥

## 许可证

本项目仅供学习和研究使用。

## 贡献

欢迎提交Issue和Pull Request来改进这个项目。 
