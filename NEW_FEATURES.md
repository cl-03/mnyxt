# mnyxt Browser - 新增功能文档

## 本次优化内容

### 1. WebView2 渲染引擎集成 (`renderer-webview2.lisp`)

实现了 WebView2 渲染引擎的框架，为真实网页渲染奠定了基础。

#### 主要功能
- **WebView2 可用性检测**: `check-webview2-availability()`
- **WebView2 初始化**: `initialize-webview2()`
- **网页加载**: `webview2-buffer-load()`, `webview2-buffer-reload()`, `webview2-buffer-stop()`
- **JavaScript 执行**: `webview2-buffer-evaluate-js()`
- **缩放控制**: `webview2-buffer-zoom-in/out/reset()`
- **导航功能**: `webview2-navigate-back()`, `webview2-navigate-forward()`
- **Cookie 管理**: `webview2-get-cookies()`, `webview2-set-cookie()`, `webview2-clear-cookies()`
- **设置配置**: `webview2-configure-settings()`

#### 使用示例
```lisp
;; 检查 WebView2 是否可用
(check-webview2-availability)

;; 初始化 WebView2
(initialize-webview2)

;; 创建 WebView2 缓冲区
(create-webview2-buffer "https://example.com")

;; 执行 JavaScript
(webview2-buffer-evaluate-js buffer "document.title")

;; 查看状态
(webview2-status)
```

#### 注意事项
当前实现是框架性的，完整的 WebView2 集成需要：
1. 安装 WebView2 SDK
2. 使用 CFFI 绑定 COM 接口
3. 创建隐藏窗口宿主 WebView2
4. 实现 COM 事件循环

参考：https://docs.microsoft.com/en-us/microsoft-edge/webview2/concepts/com

---

### 2. 剪贴板集成 (`clipboard-win32.lisp`)

实现了 Windows 系统剪贴板的完整访问功能。

#### 主要功能
- **获取文本**: `clipboard-get-text()`
- **设置文本**: `clipboard-set-text(text)`
- **复制到剪贴板**: `copy-to-clipboard(text)`
- **从剪贴板粘贴**: `paste-from-clipboard()`
- **复制 URL**: `copy-url-to-clipboard()`
- **复制标题**: `copy-title-to-clipboard()`
- **粘贴并跳转**: `paste-and-go()`
- **粘贴并搜索**: `paste-and-search()`
- **剪贴板历史**: `clipboard-add-to-history()`, `clipboard-show-history()`, `clipboard-clear-history()`
- **剪贴板状态**: `clipboard-status()`

#### 实现方式
使用 PowerShell 作为主要方法，VBScript 作为备用方案：
- `clipboard-get-text-wsh()` - 使用 PowerShell 获取剪贴板
- `clipboard-set-text-wsh()` - 使用 PowerShell 设置剪贴板
- `clipboard-set-text-vbs()` - 使用 VBScript 设置剪贴板（备用）

#### 使用示例
```lisp
;; 复制文本到剪贴板
(clipboard-set-text "Hello, World!")

;; 从剪贴板获取文本
(clipboard-get-text)

;; 复制当前 URL
(copy-url-to-clipboard)

;; 粘贴并跳转
(paste-and-go)

;; 查看剪贴板历史
(clipboard-show-history)
```

#### 新增命令
| 命令 | 功能 |
|------|------|
| `copy` | 复制选中文本 |
| `paste` | 从剪贴板粘贴 |
| `paste-and-go-command` | 粘贴 URL 并跳转 |
| `clipboard-history` | 显示剪贴板历史 |

---

### 3. 下载管理器 (`download.lisp`)

实现了完整的文件下载管理功能。

#### 主要功能
- **创建下载**: `make-download(url)`
- **开始下载**: `start-download(download)`
- **暂停下载**: `pause-download(download)`
- **恢复下载**: `resume-download(download)`
- **取消下载**: `cancel-download(download)`
- **查找下载**: `find-download(id)`
- **列出下载**: `list-downloads()`, `list-active-downloads()`
- **清除已完成**: `clear-completed-downloads()`
- **设置默认路径**: `set-default-download-path(path)`
- **下载状态**: `download-status()`
- **下载通知**: `show-download-notification(download)`

#### Download 类
```lisp
(defclass download ()
  ((id              ; 下载 ID
  (url              ; 下载 URL
  (filename         ; 文件名
  (path             ; 完整路径
  (total-bytes      ; 总字节数
  (received-bytes   ; 已接收字节数
  (start-time       ; 开始时间
  (end-time         ; 结束时间
  (state            ; 状态：waiting/in-progress/paused/completed/cancelled/failed
  (error-message    ; 错误信息
  (buffer           ; 关联的缓冲区
  (cancel-p         ; 取消标志
  (auto-open-p)))   ; 完成后自动打开
```

#### 下载状态
- `:waiting` - 等待开始
- `:in-progress` - 下载中
- `:paused` - 已暂停
- `:completed` - 已完成
- `:cancelled` - 已取消
- `:failed` - 失败

#### 使用示例
```lisp
;; 创建下载
(let ((dl (make-download "https://example.com/file.zip")))
  ;; 开始下载
  (start-download dl)
  
  ;; 暂停下载
  (pause-download dl)
  
  ;; 恢复下载
  (resume-download dl)
  
  ;; 取消下载
  (cancel-download dl))

;; 列出所有下载
(list-downloads)

;; 查看下载状态
(download-status)

;; 设置默认下载路径
(set-default-download-path "C:/Downloads/")
```

#### 新增命令
| 命令 | 功能 |
|------|------|
| `list-downloads` | 列出所有下载 |
| `clear-downloads` | 清除已完成的下载 |
| `download-status` | 显示下载管理器状态 |
| `start-download-by-id` | 通过 ID 开始下载 |
| `pause-download-by-id` | 通过 ID 暂停下载 |
| `cancel-download-by-id` | 通过 ID 取消下载 |

---

### 4. 增强的控制台 GUI (`renderer-win32-enhanced.lisp`)

提供了增强的控制台界面，作为 native GUI 的备用方案。

#### 主要功能
- **增强控制台 GUI**: `show-enhanced-console-gui()`
- **最小化 GUI**: `show-minimal-console-gui()`
- **增强的启动消息**: `show-startup-message-enhanced()`
- **增强的事件循环**: `start-gui-event-loop-enhanced()`

#### 显示内容
- 浏览器版本
- 当前页面标题
- 当前 URL
- 活动模式
- 加载状态
- 键盘快捷键参考

---

### 5. 开发者工具

#### 新增命令
| 命令 | 功能 |
|------|------|
| `inspect-buffer` | 检查当前缓冲区内部状态 |
| `evaluate-javascript` | 执行 JavaScript 代码 |
| `evaluate-javascript-in-buffer` | 在指定缓冲区执行 JavaScript |
| `view-source` | 查看页面源代码 |
| `toggle-debug-mode` | 切换调试模式 |

---

## 完整的命令列表（60+ 个）

### 导航命令
- `quit`, `open`, `switch-to-buffer`, `next-buffer`, `previous-buffer`
- `history-backwards`, `history-forwards`, `home`

### 搜索命令
- `search`, `search-web`, `search-google`, `search-bing`

### 页面控制
- `reload-buffer`, `stop-loading`, `zoom-in`, `zoom-out`, `zoom-reset`
- `evaluate-javascript`, `view-page-info`, `view-source`

### 书签管理
- `add-bookmark`, `list-bookmarks`, `open-bookmark`

### 历史管理
- `show-history`, `clear-history`

### 缓冲区管理
- `list-buffers`, `kill-buffer`, `kill-all-buffers-except-current`, `duplicate-buffer`, `close-buffer`

### 窗口管理
- `new-window`, `close-current-window`, `toggle-fullscreen`, `toggle-maximize`

### 剪贴板
- `copy`, `paste`, `paste-and-go-command`, `copy-url`, `clipboard-history`

### 下载
- `list-downloads`, `clear-downloads`, `download-status`

### 帮助
- `show-help`, `show-version`, `show-bindings`, `describe-mode`

---

## 编译和运行

### 编译
```bash
build.bat
```

### 运行
```bash
# 启动浏览器
build\mnyxt.exe

# 无头模式
build\mnyxt.exe --headless

# REPL 模式
build\mnyxt.exe --repl

# 打开 URL
build\mnyxt.exe https://example.com
```

---

## 文件结构

```
source/
├── renderer-webview2.lisp      # WebView2 渲染引擎
├── clipboard-win32.lisp        # 剪贴板集成
├── download.lisp               # 下载管理器
├── renderer-win32-enhanced.lisp # 增强控制台 GUI
├── command.lisp                # 命令系统（已扩展）
├── package.lisp                # 包定义（已导出新函数）
└── ...
```

---

## 后续改进建议

### WebView2 完全实现
1. 安装 WebView2 SDK
2. 使用 CFFI 绑定完整 COM 接口
3. 创建隐藏窗口宿主 WebView2
4. 实现所有事件处理器

### 原生窗口
1. 使用 CFFI 调用 Win32 API
2. 创建真正的 Windows 窗口
3. 实现窗口消息循环

### 下载增强
1. 多线程下载支持
2. 断点续传
3. 下载速度限制
4. 批量下载管理

### 剪贴板增强
1. 支持 HTML 格式
2. 支持图片格式
3. 跨进程剪贴板同步

---

## 版本信息

- **版本**: 0.2.0-dev
- **构建日期**: 2026-04-05
- **SBCL 版本**: 2.5.8
- **平台**: Windows 10/11
