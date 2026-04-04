# mnyxt 浏览器 - Windows 安装指南

## 快速开始

### 第一步：安装 SBCL

1. 访问 http://www.sbcl.org/platform.html
2. 下载 Windows x86_64 安装包
3. 运行安装程序（默认安装到 `D:\SBCL\` 或 `C:\Program Files\sbcl\`）
4. 验证安装：
   ```cmd
   sbcl --version
   ```

### 第二步：安装 Quicklisp

1. 下载 Quicklisp：
   ```powershell
   # 使用 PowerShell 下载
   Invoke-WebRequest -Uri "https://beta.quicklisp.org/quicklisp.lisp" -OutFile "$env:TEMP\quicklisp.lisp"
   ```

2. 安装 Quicklisp：
   ```cmd
   sbcl --load quicklisp.lisp ^
        --eval "(quicklisp-quickstart:install)" ^
        --eval "(ql:add-to-init-file)" ^
        --quit
   ```

### 第三步：安装依赖

运行安装脚本：
```cmd
install-deps.bat
```

或者手动安装：
```cmd
sbcl --load %USERPROFILE%\quicklisp\setup.lisp ^
     --eval "(ql:quickload '(alexandria serapeum closer-mop bordeaux-threads calispel quri str log local-time hooks lparallel trivial-types fset containers uiop asdf) :prompt nil)" ^
     --quit
```

### 第四步：编译 mnyxt

```cmd
build.bat
```

编译完成后，可执行文件位于 `build\mnyxt.exe`

## 运行 mnyxt

### 直接运行
```cmd
build\mnyxt.exe
```

### 带参数运行
```cmd
build\mnyxt.exe --help
build\mnyxt.exe https://example.com
build\mnyxt.exe --repl
```

## 从 REPL 启动（开发模式）

```cmd
sbcl
```

```lisp
;; 加载 mnyxt
(ql:quickload :mnyxt)

;; 进入包
(in-package #:mnyxt)

;; 启动浏览器
(main)
```

## 故障排除

### 问题：找不到 SBCL

**解决方案：** 将 SBCL 添加到 PATH
```cmd
setx PATH "%PATH%;D:\SBCL"
```

### 问题：Quicklisp 下载失败

**解决方案：** 手动下载 quicklisp.lisp
1. 访问 https://beta.quicklisp.org/quicklisp.lisp
2. 保存文件到本地
3. 重新运行安装命令

### 问题：依赖安装失败

**解决方案：** 检查网络连接，或使用镜像：
```lisp
(ql:quickload :mnyxt :prompt nil)
```

### 问题：GTK 相关错误

mnyxt 当前版本使用 FFI 存根，不需要 GTK 运行时。
如需完整的 GUI 支持，需要安装 GTK3 for Windows：
https://github.com/tschoonj/GTK-for-Windows-Runtime-Environment-Installer

## 配置文件

首次运行时，会在以下位置创建配置文件：

- 配置文件：`%APPDATA%\mnyxt\config.lisp`
- 数据目录：`%LOCALAPPDATA%\mnyxt\`
- 历史文件：`%LOCALAPPDATA%\mnyxt\history.lisp`
- 书签文件：`%LOCALAPPDATA%\mnyxt\bookmarks.lisp`

### 示例配置

```lisp
(in-package #:mnyxt)

;; 设置暗色主题
(set-current-theme +dark-theme+)

;; 定义自定义命令
(define-command my-home ()
  "Open my home page."
  (switch-to-buffer "https://example.com"))
```

## 命令行参数

| 参数 | 说明 |
|------|------|
| `-h, --help` | 显示帮助 |
| `-v, --version` | 显示版本 |
| `-c FILE, --config FILE` | 指定配置文件 |
| `-p NAME, --profile NAME` | 使用指定配置 |
| `--headless` | 无头模式 |
| `--repl` | 启动 REPL |
| `--no-config` | 不加载配置 |
| `--debug` | 调试模式 |

## 系统要求

- Windows 10/11 (x86_64)
- SBCL 2.0+
- 512MB+ 内存
- 100MB 磁盘空间

## 版本

当前版本：0.1.0

## 许可证

BSD-3-Clause
