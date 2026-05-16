# 🔐 Secure Password Manager - 安全密码管理器

一个使用苹果芯片安全隔离区(Secure Enclave)的macOS密码管理应用。

## ✨ 功能特点

- **硬件级安全**: 加密密钥存储在苹果芯片的安全隔离区中，无法导出
- **生物识别保护**: 每次访问密码需要触控ID或系统密码验证
- **强加密**: 使用ECIES加密算法(AES-256-GCM)保护您的密码
- **密码强度检测**: 实时评估密码安全性
- **内置密码生成器**: 一键生成高安全性密码
- **简洁易用**: 现代化SwiftUI界面

## 📋 系统要求

- macOS 13.0 (Ventura) 或更高版本
- 苹果芯片 (M1/M2/M3 系列)
- Xcode 15 或更高版本

## 🚀 快速开始

### 方法1: 使用Xcode创建项目 (推荐)

1. **打开Xcode**，创建新的macOS项目
   - 选择 "macOS" → "App"
   - 界面选择 "SwiftUI"
   - 语言选择 "Swift"
   - 项目名称: "SecurePasswordManager"

2. **设置项目配置**
   - 在项目设置的 "Signing & Capabilities" 标签中：
     - 设置正确的 "Bundle Identifier" (例如: com.yourname.SecurePasswordManager)
     - 选择您的开发团队
     - 确保 "Signing Certificate" 设置正确

3. **添加源文件**
   - 将 `Sources/` 目录下的所有 `.swift` 文件拖入Xcode项目中
   - 确保勾选 "Copy items if needed"

4. **删除默认文件**
   - 删除Xcode自动生成的 `ContentView.swift` 和 `***App.swift` 文件
   - 确保我们提供的文件被正确添加

5. **构建并运行**
   - 按 `Cmd + R` 或点击运行按钮

### 方法2: 手动编译

```bash
# 进入项目目录
cd /path/to/solo-18

# 使用swiftc直接编译
swiftc -o SecurePasswordManager \
  Sources/SecurePasswordManagerApp.swift \
  Sources/ContentView.swift \
  Sources/SecureEnclaveManager.swift \
  Sources/BiometricAuthManager.swift \
  Sources/PasswordStore.swift \
  -framework SwiftUI \
  -framework Security \
  -framework LocalAuthentication
```

## 🔧 核心技术实现

### Secure Enclave 密钥管理

应用使用 Apple 的 Security 框架与安全隔离区交互：

```swift
// 密钥存储在安全隔离区中，无法导出
let attributes: [CFString: Any] = [
    kSecAttrKeyType: kSecAttrKeyTypeECSECPrimeRandom,
    kSecAttrKeySizeInBits: 256,
    kSecAttrTokenID: kSecAttrTokenIDSecureEnclave,  // 关键：指定使用安全隔离区
    kSecPrivateKeyAttrs: [
        kSecAttrIsPermanent: true,
        kSecAttrApplicationTag: "com.securepasswordmanager.enclavekey",
        kSecAttrAccessControl: accessControl
    ]
]
```

### 加密流程

1. 生成ECDSA密钥对（私钥在安全隔离区中）
2. 使用公钥加密密码数据
3. 加密后的数据存储在本地
4. 解密时必须通过生物识别验证，然后使用安全隔离区中的私钥解密

### 生物识别验证

```swift
// 支持触控ID或系统密码验证
let policy = LAPolicy.deviceOwnerAuthentication
context.evaluatePolicy(policy, localizedReason: "验证身份以访问密码") { success, error in
    // 验证结果处理
}
```

## 📁 文件说明

```
solo-18/
├── Package.swift                          # Swift包配置文件
├── build.sh                               # 构建说明脚本
├── README.md                              # 本说明文件
└── Sources/
    ├── SecurePasswordManagerApp.swift     # 应用入口
    ├── ContentView.swift                  # 主界面和所有视图
    ├── SecureEnclaveManager.swift         # 安全隔离区密钥管理
    ├── BiometricAuthManager.swift         # 生物识别认证
    ├── PasswordStore.swift                # 密码数据存储管理
    └── Resources/
        └── Info.plist                     # 应用配置
```

## 🔒 安全设计

### 安全隔离区优势

- **硬件隔离**: 密钥操作在独立的安全处理器中执行
- **不可导出**: 私钥永远不会离开安全隔离区
- **防暴力破解**: 硬件级别的尝试限制
- **系统完整性保护**: 与Secure Boot和系统完整性保护集成

### 数据保护

- 密码使用AES-256-GCM加密
- 加密密钥受安全隔离区保护
- 元数据（标题、用户名等）以明文存储
- 加密的密码数据存储在UserDefaults中

## 🎯 使用指南

### 首次启动

1. 应用会提示使用触控ID或密码解锁
2. 首次运行时会自动在安全隔离区中生成密钥对
3. 验证成功后即可进入主界面

### 添加密码

1. 点击工具栏中的 "+" 按钮
2. 填写标题、用户名、密码
3. 可选：填写网址和备注
4. 点击"保存"

### 查看密码

1. 在左侧列表选择一个密码条目
2. 点击密码栏的眼睛图标
3. 通过生物识别验证后即可看到明文密码
4. 点击复制图标将密码复制到剪贴板

### 编辑或删除

1. 选择密码条目
2. 点击"编辑"修改信息
3. 点击"删除"删除条目

## ⚠️ 重要提示

1. **备份**: 建议定期导出您的密码列表。安全隔离区密钥与设备绑定，如果设备损坏，加密的密码数据将无法解密！

2. **代码签名**: Secure Enclave功能需要有效的代码签名才能正常工作。在Xcode中正确配置签名设置。

3. **权限**: 首次使用生物识别时，系统会请求权限，请允许。

4. **数据位置**: 密码数据存储在 UserDefaults 中，位置：
   ```
   ~/Library/Preferences/com.yourname.SecurePasswordManager.plist
   ```

## 🐛 故障排除

### 无法生成密钥

- 确保使用的是苹果芯片设备（不是Intel芯片）
- 检查macOS版本是否为13.0或更高
- 确保项目已正确签名

### 生物识别不工作

- 检查系统偏好设置中的触控ID设置
- 确保应用有权限使用生物识别
- 尝试使用系统密码作为备选方案

### 构建错误

- 确保使用Xcode 15或更高版本
- 检查所有源文件都已正确添加到项目
- 清理构建文件夹（Product → Clean Build Folder）

## 📄 许可证

本项目仅供学习和个人使用。

## 🤝 贡献

欢迎提交问题和改进建议！

---

**注意**: 本应用提供了强大的安全保护，但请始终保持良好的安全习惯，定期备份重要数据。