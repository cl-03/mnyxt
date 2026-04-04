# mnyxt 浏览器 - 安装和部署指南

## 系统要求

### Windows 10/11 (x86_64)
- SBCL 2.0+ (Steel Bank Common Lisp)
- GTK3+ for Windows
- 至少 512MB 可用内存
- 约 100MB 磁盘空间

## 方法一：从源码编译（推荐）

### 1. 安装依赖

#### 安装 SBCL
1. 访问 https://www.sbcl.org/platforms.html
2. 下载 Windows x86_64 安装包
3. 运行安装程序，默认安装到 `C:\Program Files\sbcl\`
4. 将 SBCL 添加到 PATH：
   ```powershell
   setx PATH "%PATH%;C:\Program Files\sbcl\bin"
   ```

#### 安装 GTK3+ for Windows
1. 访问 https://github.com/tschoonj/GTK-for-Windows-Runtime-Environment-Installer
2. 下载 GTK3 安装包
3. 运行安装程序

#### 安装 Quicklisp
1. 下载 https://beta.quicklisp.org/quicklisp.lisp
2. 启动 SBCL：
   ```powershell
   sbcl
   ```
3. 在 REPL 中执行：
   ```lisp
   (load "quicklisp.lisp")
   (quicklisp-quickstart:install)
   (ql:add-to-init-file)
   (quit)
   ```

### 2. 安装系统依赖

启动 SBCL 并安装依赖：
```lisp
(ql:quickload '(alexandria serapeum closer-mop bordeaux-threads
                  calispel quri str log local-time cl+ssl dexador
                  jonathan hooks lparallel trivial-types fset
                  containers symbol-designators function-designators
                  uiop asdf spinneret clss plump lquery))
```

### 3. 编译 mnyxt

#### 方式 A：使用构建脚本
```powershell
# 在项目目录执行
.\build.bat
```

#### 方式 B：手动编译
```powershell
sbcl --load build.lisp --quit
```

### 4. 运行 mnyxt

编译完成后：
```powershell
# 直接运行
.\mnyxt.exe

# 或带参数运行
.\mnyxt.exe --help
.\mnyxt.exe https://example.com
```

## 方法二：使用预编译包

### 安装步骤
1. 下载 `mnyxt-0.1.0-windows-x86_64.zip`
2. 解压到任意目录（如 `C:\Program Files\mnyxt\`）
3. 双击 `mnyxt.exe` 运行

## 命令行参数

| 参数 | 说明 |
|------|------|
| `-h, --help` | 显示帮助信息 |
| `-v, --version` | 显示版本信息 |
| `-c FILE, --config FILE` | 指定配置文件 |
| `-p NAME, --profile NAME` | 使用指定配置文件 |
| `--headless` | 无头模式运行 |
| `--repl` | 启动后进入 REPL |
| `--no-config` | 不加载用户配置 |
| `--debug` | 启用调试输出 |

## 配置文件

### 位置
- 配置文件：`%APPDATA%\mnyxt\config.lisp`
- 数据目录：`%LOCALAPPDATA%\mnyxt\`
- 缓存目录：`%LOCALAPPDATA%\mnyxt\cache\`

### 示例配置
```lisp
(in-package #:mnyxt)

;; 设置默认搜索引擎
(define-configuration buffer
  ((default-search-engine "https://google.com/search?q=")))

;; 自定义键绑定
(define-configuration input-context
  ((keybindings (list (cons "C-t" 'open)))))

;; 设置主题
(set-current-theme +dark-theme+)
```

## 故障排除

### SBCL 找不到
确保 SBCL 已添加到 PATH：
```powershell
sbcl --version
```

### GTK 错误
确保 GTK3 运行时已正确安装：
```powershell
# 检查 GTK 是否可用
pkg-config --modversion gtk+-3.0
```

### 依赖缺失
```lisp
;; 在 SBCL 中重新安装依赖
(ql:quickload :mnyxt)
```

## 卸载

1. 删除安装目录
2. 删除用户数据（可选）：
   ```powershell
   Remove-Item -Recurse -Force "$env:APPDATA\mnyxt"
   Remove-Item -Recurse -Force "$env:LOCALAPPDATA\mnyxt"
   ```

## 开发者模式

### 从 REPL 启动
```lisp
(ql:quickload :mnyxt)
(in-package #:mnyxt)
(main)
```

### 调试模式
```powershell
mnyxt.exe --debug --repl
```

## 更多信息

- 源码：https://github.com/your-org/mnyxt
- 问题反馈：https://github.com/your-org/mnyxt/issues
