# mnyxt 浏览器 - Windows 安装指南

## 概述

mnyxt 是一个使用 Common Lisp 构建的极简类 Nyxt 浏览器。本项目包含 26 个源文件，实现了完整的浏览器架构。

## 系统要求

- Windows 10/11 (x86_64)
- SBCL 2.0+ (Steel Bank Common Lisp)
- 至少 512MB 可用内存
- 约 100MB 磁盘空间

## 快速安装

### 步骤 1: 安装 SBCL

1. 下载 SBCL Windows 安装包:
   - 官方: http://www.sbcl.org/platform.html
   - 或从 D:\SBCL\ 使用已安装版本

2. 运行安装程序，或确认 SBCL 可用:
   ```cmd
   sbcl --version
   ```

### 步骤 2: 安装 Quicklisp

1. 下载 Quicklisp:
   ```powershell
   # 使用 PowerShell
   Invoke-WebRequest -Uri "https://beta.quicklisp.org/quicklisp.lisp" -OutFile "$env:TEMP\quicklisp.lisp"
   ```
   
   或使用已下载的文件:
   ```
   D:\quicklisp.lisp
   ```

2. 安装 Quicklisp:
   ```cmd
   sbcl --load quicklisp.lisp ^
        --eval "(quicklisp-quickstart:install)" ^
        --eval "(ql:add-to-init-file)" ^
        --quit
   ```

### 步骤 3: 安装依赖

运行自动安装脚本:
```cmd
cd D:\LISP\mnyxt
install-deps.bat
```

或手动安装:
```cmd
sbcl --load %USERPROFILE%\quicklisp\setup.lisp ^
     --eval "(ql:quickload '(alexandria closer-mop bordeaux-threads quri str local-time uiop asdf) :prompt nil)" ^
     --quit
```

### 步骤 4: 加载 mnyxt

```cmd
sbcl --load %USERPROFILE%\quicklisp\setup.lisp ^
     --eval "(asdf:initialize-source-registry '(:source-registry (:tree \"D:/LISP/mnyxt/\") :inherit-configuration))" ^
     --eval "(asdf:load-system :mnyxt)" ^
     --eval "(in-package #:mnyxt)" ^
     --eval "(main)"
```

## 从源代码编译

### 使用构建脚本

```cmd
cd D:\LISP\mnyxt
build.bat
```

编译后的可执行文件位于: `build\mnyxt.exe`

### 手动编译

```cmd
sbcl --load build.lisp --quit
```

## 运行 mnyxt

### 直接从源码运行

```cmd
cd D:\LISP\mnyxt
run.bat
```

### 运行编译后的版本

```cmd
build\mnyxt.exe
```

### 命令行参数

```
mnyxt [OPTIONS] [URLs...]

选项:
  -h, --help              显示帮助信息
  -v, --version           显示版本信息
  -c FILE, --config FILE  指定配置文件
  -p NAME, --profile NAME 使用指定配置
  --headless              无头模式运行
  --repl                  启动后进入 REPL
  --no-config             不加载用户配置
  --debug                 启用调试输出

示例:
  mnyxt                           # 启动浏览器
  mnyxt https://example.com       # 打开 URL
  mnyxt --repl                    # 进入 REPL 模式
```

## 开发模式

### 从 REPL 启动

```cmd
sbcl
```

```lisp
;; 加载 ASDF 配置
(asdf:initialize-source-registry
 '(:source-registry (:tree "D:/LISP/mnyxt/") :inherit-configuration))

;; 加载 mnyxt
(asdf:load-system :mnyxt)

;; 进入包
(in-package #:mnyxt)

;; 启动浏览器
(main)
```

### 交互式测试

```lisp
(in-package #:mnyxt)

;; 创建浏览器
(defparameter *browser* (make-browser))

;; 创建窗口
(defparameter *window* (make-window))

;; 创建缓冲区
(defparameter *buffer* (make-buffer :url "https://example.com"))

;; 查看状态
(buffer-list)
(window-list)
```

## 项目结构

```
D:\LISP\mnyxt/
├── mnyxt.asd              # ASDF 系统定义
├── source/
│   ├── package.lisp       # 包定义
│   ├── utilities.lisp     # 工具函数
│   ├── types.lisp         # 类型定义
│   ├── conditions.lisp    # 条件系统
│   ├── concurrency.lisp   # 并发原语
│   ├── time.lisp          # 时间工具
│   ├── configuration.lisp # 配置系统
│   ├── user-files.lisp    # 用户文件路径
│   ├── files.lisp         # 文件对话框/下载/书签
│   ├── theme.lisp         # 主题系统
│   ├── renderer.lisp      # 渲染器接口
│   ├── buffer.lisp        # 缓冲区类
│   ├── window.lisp        # 窗口类
│   ├── browser.lisp       # 浏览器类
│   ├── mode.lisp          # 模式系统
│   ├── command.lisp       # 命令系统
│   ├── input.lisp         # 输入处理
│   ├── keyscheme.lisp     # 键方案
│   ├── hook.lisp          # Hook 系统
│   ├── prompter.lisp      # 提示器
│   ├── prompt-buffer.lisp # 提示缓冲区
│   ├── status.lisp        # 状态栏
│   ├── message.lisp       # 消息缓冲
│   ├── history.lisp       # 历史记录
│   ├── dom.lisp           # DOM 操作
│   └── start.lisp         # 启动流程
├── build.lisp             # 构建脚本
├── build.bat              # Windows 构建脚本
├── install-deps.bat       # 依赖安装脚本
├── run.bat                # 运行脚本
├── package.bat            # 打包脚本
├── INSTALL.md             # 安装指南
└── README-Windows.md      # Windows 特定指南
```

## 核心功能

### 已实现的功能

1. **核心架构**
   - 包系统和模块组织
   - CLOS 类定义系统
   - Hook 系统（自包含实现）
   - 并发原语（基于 bordeaux-threads）

2. **浏览器功能**
   - 浏览器/窗口/缓冲区管理
   - 历史记录管理
   - 主题系统（默认/深色/简约）

3. **用户界面**
   - 状态栏
   - 消息缓冲
   - 提示缓冲系统
   - 命令系统

4. **输入处理**
   - 键方案管理
   - 输入上下文
   - 命令绑定

5. **文件管理**
   - 下载管理
   - 书签管理
   - 会话保存/恢复
   - 历史记录持久化

### 待实现的功能

1. **渲染器后端**
   - cl-webkit/GTK 集成
   - 实际网页渲染
   - JavaScript 执行

2. **完整 GUI**
   - GTK 窗口创建
   - 实际键盘事件处理
   - 鼠标事件处理

3. **网络功能**
   - HTTP 请求处理
   - Cookie 管理
   - SSL/TLS 证书

## 故障排除

### SBCL 找不到

确保 SBCL 已添加到 PATH:
```cmd
setx PATH "%PATH%;D:\SBCL"
```

### Quicklisp 安装失败

手动下载并安装:
```cmd
# 1. 下载 quicklisp.lisp
curl -o quicklisp.lisp https://beta.quicklisp.org/quicklisp.lisp

# 2. 安装
sbcl --load quicklisp.lisp --eval "(quicklisp-quickstart:install)" --quit
```

### 依赖安装失败

检查网络连接，或手动安装单个依赖:
```lisp
(ql:quickload 'alexandria)
(ql:quickload 'bordeaux-threads)
(ql:quickload 'quri)
```

### 编译错误

清除 ASDF 缓存后重试:
```cmd
# 删除缓存
rm -rf %USERPROFILE%\AppData\Local\cache\common-lisp\

# 重新加载
sbcl --eval "(asdf:clear-source-registry)" --quit
```

## 技术架构

mnyxt 采用与 Nyxt 相同的架构模式:

1. **MVC 模式**: 缓冲区 (Model) / 窗口 (View) / 命令 (Controller)
2. **Hook 系统**: 事件驱动的扩展机制
3. **模式系统**: 可扩展的键盘绑定和行为
4. **CSP 并发**: 使用通道进行线程间通信

## 版本

当前版本：0.1.0 (Alpha)

## 许可证

BSD-3-Clause

## 贡献

欢迎提交问题和补丁！

源码仓库：https://github.com/your-org/mnyxt
