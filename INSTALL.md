# mnyxt 浏览器 - 安装和部署指南

## 系统要求

### Windows 10/11 (x86_64)
- **无需额外依赖！** 已使用 SBCL 2.5.8 编译为独立可执行文件
- 约 70MB 磁盘空间

## 快速开始（推荐）

### 使用预编译可执行文件

1. 直接进入 `build` 目录
2. 双击 `mnyxt.exe` 或命令行运行：
   ```cmd
   build\mnyxt.exe
   ```

这就是全部！无需安装 SBCL、GTK 或其他依赖。

---

## 开发者模式：从源码编译

如果你需要修改源码后重新编译：

### 前提条件

1. **SBCL 2.0+**: https://www.sbcl.org/platform.html
2. **Quicklisp**: https://www.quicklisp.org/

### 编译步骤

```cmd
REM 1. 安装依赖库
(ql:quickload :mnyxt)

REM 2. 编译可执行文件
build.bat

REM 或手动编译
sbcl --load build.lisp --quit
```

### 运行编译后的可执行文件

```cmd
build\mnyxt.exe
```

---

---

## 命令行参数

| 参数 | 说明 |
|------|------|
| `-h, --help` | 显示帮助信息 |
| `-v, --version` | 显示版本信息 |
| `--repl` | 启动后进入 REPL |
| `--headless` | 无头模式运行 |

### 使用示例

```cmd
REM 启动浏览器
mnyxt.exe

REM 打开指定 URL
mnyxt.exe https://example.com

REM 查看帮助
mnyxt.exe --help

REM REPL 模式
mnyxt.exe --repl
```

---

## 目录结构

```
mnyxt/
├── build/              # 编译输出目录
│   └── mnyxt.exe       # Windows 可执行文件 (约 66MB)
├── source/             # 源代码 (26 个 Lisp 文件)
├── build.lisp          # 编译脚本
├── build.bat           # Windows 编译脚本
├── run.bat             # Windows 运行脚本
├── install-deps.bat    # 依赖安装脚本
└── mnyxt.asd           # ASDF 系统定义
```

---

## 故障排除

### 问题：双击 mnyxt.exe 无反应

**解决**: mnyxt 目前需要在命令行中运行以查看输出：
```cmd
build\mnyxt.exe
```

### 问题：运行时提示"无法启动代码"

**解决**: 确保安装了 Microsoft Visual C++ Redistributable:
https://aka.ms/vs/17/release/vc_redist.x64.exe

### 问题：SBCL 编译错误

**解决**: 清理 FASL 文件后重新编译：
```cmd
REM 删除 source 目录下的 .fasl 文件
del /Q source\*.fasl
build.bat
```

---

## 版本信息

- **mnyxt 版本**: 0.1.0
- **构建日期**: 2026-04-05
- **SBCL 版本**: 2.5.8
- **目标平台**: Windows x86_64
- **可执行文件大小**: 约 66MB

---

## 更多信息

- 问题反馈：https://github.com/your-org/mnyxt/issues
