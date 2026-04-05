# mnyxt - 极简 Common Lisp 浏览器

[![License](https://img.shields.io/badge/license-BSD--3-blue.svg)](LICENSE)
[![Common Lisp](https://img.shields.io/badge/language-Common%20Lisp-orange.svg)](https://common-lisp.net/)
[![Platform](https://img.shields.io/badge/platform-Windows%20%7C%20Linux%20%7C%20macOS-lightgrey.svg)](README.md)

mnyxt 是一个使用 Common Lisp 从头实现的极简主义、键盘驱动的 Web 浏览器。项目灵感来源于 [Nyxt](https://nyxt.atlas.engineer/)，但代码完全独立编写，旨在学习和展示如何用 Lisp 构建现代应用程序。

---

## ✨ 特性

- **键盘驱动**: 所有操作都可以通过键盘快捷键完成
- **可编程**: 使用 Common Lisp 编写配置和扩展
- **模式系统**: 支持多种键盘模式（基础、Emacs、Vi）
- **Hook 系统**: 灵活的事件驱动架构
- **命令系统**: 可扩展的用户命令
- **历史记录**: 完整的浏览历史管理
- **书签系统**: 标签化的书签管理
- **主题支持**: 可自定义颜色和字体

---

## 🚀 快速开始

### Windows 用户

**无需安装任何依赖！** 下载预编译的可执行文件即可运行：

```cmd
cd build
mnyxt.exe
```

或者双击 `build\mnyxt.exe`。

### 从源码编译

#### 前提条件

1. **SBCL 2.0+**: [下载链接](http://www.sbcl.org/platform.html)
2. **Quicklisp**: [下载链接](https://www.quicklisp.org/)

#### 编译步骤

```bash
# 1. 克隆仓库
git clone https://github.com/your-org/mnyxt.git
cd mnyxt

# 2. 安装依赖 (可选，SBCL 会提示安装)
sbcl --load install-deps.lisp

# 3. 编译
sbcl --load build.lisp --quit

# 4. 运行
build/mnyxt.exe  # Windows
build/mnyxt      # Linux/macOS
```

---

## 📖 文档

| 文档 | 说明 |
|------|------|
| [INSTALL.md](INSTALL.md) | 详细安装指南 |
| [docs/dependencies.md](docs/dependencies.md) | 依赖库分析 |
| [docs/source-analysis.md](docs/source-analysis.md) | 源码解析文档 |

---

## 🎯 使用指南

### 命令行参数

```bash
mnyxt [OPTIONS] [URLs...]

选项:
  -h, --help              显示帮助
  -v, --version           显示版本
  -c, --config FILE       指定配置文件
  -p, --profile NAME      使用指定配置
  --headless              无头模式
  --repl                  启动 REPL
  --no-config             不加载配置
  --debug                 调试模式
```

### 内置命令

| 命令 | 快捷键 | 说明 |
|------|--------|------|
| `open` | `C-l` | 打开 URL |
| `quit` | `C-q` | 退出浏览器 |
| `switch-to-buffer` | `C-b` | 切换缓冲区 |
| `history-backwards` | `C-h` | 后退 |
| `history-forwards` | `C-j` | 前进 |
| `reload-buffer` | `C-r` | 刷新 |

### 配置文件

首次运行时会在以下位置创建配置文件：

- **Windows**: `%APPDATA%\mnyxt\config.lisp`
- **Linux**: `~/.config/mnyxt/config.lisp`
- **macOS**: `~/Library/Application Support/mnyxt/config.lisp`

**示例配置**:

```lisp
(in-package #:mnyxt)

;; 设置主页
(define-command my-home ()
  "Open my home page."
  (switch-to-buffer "https://example.com"))

;; 绑定快捷键
(bind-key "C-h" 'my-home)

;; 设置暗色主题
(set-current-theme +dark-theme+)
```

---

## 🏗️ 架构概览

```
┌─────────────────────────────────────────┐
│           User Interface                │
│  prompter │ status │ message │ theme    │
├─────────────────────────────────────────┤
│           Application Core              │
│  browser  │ window │ buffer │ mode      │
├─────────────────────────────────────────┤
│           Services                      │
│  command  │ hook   │ input  │ history   │
├─────────────────────────────────────────┤
│           Infrastructure                │
│  concurrency │ types │ conditions │ dom │
└─────────────────────────────────────────┘
```

### 核心组件

| 组件 | 文件 | 说明 |
|------|------|------|
| **Browser** | `browser.lisp` | 顶层对象，管理窗口和缓冲区 |
| **Window** | `window.lisp` | 显示缓冲区的视图 |
| **Buffer** | `buffer.lisp` | 内容显示和导航的基本单位 |
| **Mode** | `mode.lisp` | 键盘模式和键位绑定 |
| **Command** | `command.lisp` | 用户命令定义和执行 |
| **Hook** | `hook.lisp` | 事件驱动的 Hook 系统 |
| **DOM** | `dom.lisp` | DOM 树表示和操作 |

---

## 📦 依赖库

mnyxt 依赖以下 Common Lisp 库（通过 Quicklisp 自动安装）：

| 库 | 用途 |
|-----|------|
| `alexandria` | 通用工具函数 |
| `closer-mop` | MOP 支持 |
| `bordeaux-threads` | 线程抽象 |
| `quri` | URI 处理 |
| `str` | 字符串处理 |
| `local-time` | 时间处理 |
| `uiop` | 系统接口 |
| `asdf` | 构建系统 |

详见 [docs/dependencies.md](docs/dependencies.md)。

---

## 🛠️ 开发

### 项目结构

```
mnyxt/
├── source/             # 源代码 (26 个 Lisp 文件)
│   ├── package.lisp    # 包定义
│   ├── start.lisp      # 启动流程
│   ├── browser.lisp    # 浏览器类
│   ├── buffer.lisp     # 缓冲区类
│   ├── window.lisp     # 窗口类
│   ├── mode.lisp       # 模式系统
│   ├── command.lisp    # 命令系统
│   ├── hook.lisp       # Hook 系统
│   ├── dom.lisp        # DOM 操作
│   └── ...
├── build/              # 编译输出
│   └── mnyxt.exe       # Windows 可执行文件 (~66MB)
├── docs/               # 文档
│   ├── dependencies.md # 依赖分析
│   └── source-analysis.md # 源码解析
├── build.lisp          # 编译脚本
├── mnyxt.asd           # ASDF 系统定义
└── README.md           # 本文件
```

### REPL 开发

```bash
sbcl --load quicklisp/setup.lisp
```

```lisp
;; 加载 mnyxt
(ql:quickload :mnyxt)

;; 进入包
(in-package #:mnyxt)

;; 启动浏览器
(main)

;; 或使用 REPL 模式
(main '("--repl"))
```

### 运行测试

```lisp
(ql:quickload :mnyxt-tests)
(asdf:test-system :mnyxt)
```

---

## 🤝 贡献

欢迎贡献！请遵循以下步骤：

1. Fork 本仓库
2. 创建功能分支 (`git checkout -b feature/amazing-feature`)
3. 提交更改 (`git commit -m 'Add amazing feature'`)
4. 推送到分支 (`git push origin feature/amazing-feature`)
5. 提交 Pull Request

---

## 📝 更新日志

### v0.1.0 (2026-04-05)

- ✅ 核心浏览器功能实现
- ✅ 缓冲区管理（创建、删除、切换）
- ✅ 窗口管理（多窗口支持）
- ✅ 历史记录系统
- ✅ 书签系统
- ✅ Hook 系统
- ✅ 命令系统
- ✅ 模式系统
- ✅ DOM 操作
- ✅ 主题系统
- ✅ Windows 独立可执行文件

### 计划中

- [ ] 完整的 GUI 渲染后端（GTK3）
- [ ] JavaScript 执行支持
- [ ] CSS 渲染
- [ ] 网络请求处理
- [ ] Cookie 管理
- [ ] 下载管理
- [ ] 更多内置命令

---

## 📄 许可证

BSD-3-Clause - 详见 [LICENSE](LICENSE) 文件。

---

## 🙏 致谢

- [Nyxt](https://nyxt.atlas.engineer/) - 灵感和设计理念
- [Common Lisp](https://common-lisp.net/) - 编程语言
- [Quicklisp](https://www.quicklisp.org/) - 依赖管理
- [SBCL](http://www.sbcl.org/) - Lisp 实现

---

## 📬 联系方式

- 问题反馈：[GitHub Issues](https://github.com/your-org/mnyxt/issues)
- 讨论区：[GitHub Discussions](https://github.com/your-org/mnyxt/discussions)

---

*Built with Common Lisp ❤️*
