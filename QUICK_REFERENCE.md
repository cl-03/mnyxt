# mnyxt Browser - Quick Reference Card

## 启动命令

```bash
mnyxt.exe                    # 启动浏览器
mnyxt.exe --help             # 显示帮助
mnyxt.exe --version          # 显示版本
mnyxt.exe --headless         # 无头模式
mnyxt.exe --repl             # REPL 模式
mnyxt.exe <URL>              # 打开 URL
mnyxt.exe -p <profile>       # 使用指定配置文件
```

## 键盘快捷键

### 基础导航
| 快捷键 | 功能 |
|--------|------|
| `C-l` | 打开 URL |
| `C-q` | 退出 |
| `C-h` | 后退 |
| `C-j` | 前进 |
| `C-r` | 刷新 |
| `C-t` | 新标签页 |
| `C-w` | 关闭标签页 |

### 命令执行
| 快捷键 | 功能 |
|--------|------|
| `M-x` | 执行命令 |
| `F1` | 帮助 |
| `C-p` | 提示输入 |

### 标签页管理
| 快捷键 | 功能 |
|--------|------|
| `M-n` | 下一个标签页 |
| `M-p` | 上一个标签页 |

### 缩放
| 快捷键 | 功能 |
|--------|------|
| `M-0` | 重置缩放 |
| `M-+` | 放大 |
| `M--` | 缩小 |

## 常用命令

### 导航命令
- `open` - 打开 URL
- `switch-to-buffer` - 切换缓冲区
- `next-buffer` - 下一个缓冲区
- `previous-buffer` - 上一个缓冲区
- `history-backwards` - 后退
- `history-forwards` - 前进

### 搜索命令
- `search <query>` - 搜索（使用 DuckDuckGo）
- `search-web <query>` - 搜索网络
- `search-google <query>` - Google 搜索
- `search-bing <query>` - Bing 搜索

### 书签命令
- `add-bookmark` - 添加书签
- `list-bookmarks` - 列出书签
- `open-bookmark <url>` - 打开书签

### 缓冲区管理
- `list-buffers` - 列出缓冲区
- `kill-buffer` - 关闭缓冲区
- `duplicate-buffer` - 复制缓冲区
- `reload-buffer` - 重新加载

### 页面命令
- `zoom-in` - 放大
- `zoom-out` - 缩小
- `zoom-reset` - 重置缩放
- `view-page-info` - 查看页面信息
- `copy-current-url` - 复制当前 URL

### 历史命令
- `show-history` - 显示历史
- `clear-history` - 清除历史

### 剪贴板命令
- `copy` - 复制选中文本
- `paste` - 从剪贴板粘贴
- `paste-and-go-command` - 粘贴 URL 并跳转
- `copy-url` - 复制当前 URL
- `clipboard-history` - 显示剪贴板历史

### 下载命令
- `list-downloads` - 列出所有下载
- `clear-downloads` - 清除已完成的下载
- `download-status` - 显示下载状态

### 帮助命令
- `show-help` - 显示帮助
- `show-version` - 显示版本
- `show-bindings` - 显示键绑定

## 模式

### 可用模式
- `normal-mode` - 默认模式
- `insert-mode` - 输入模式
- `caret-mode` - 光标导航模式
- `pass-mode` - 穿透模式（将按键传递给网页）
- `dark-mode` - 暗色模式
- `zen-mode` - 禅模式（无干扰）
- `focus-mode` - 专注模式（全屏）
- `no-images-mode` - 无图片模式
- `no-javascript-mode` - 无 JavaScript 模式

### 模式命令
- 启用模式：`(enable-modes* '(dark-mode) (current-buffer))`
- 禁用模式：`(disable-modes* '(dark-mode) (current-buffer))`
- 切换模式：`(toggle-mode 'dark-mode (current-buffer))`
- 列出活动模式：`(list-active-modes (current-buffer))`

## 配置示例

```lisp
;; 设置暗色主题
(set-current-theme +dark-theme+)

;; 配置浏览器
(define-configuration browser
  ((default-homepage "https://www.google.com")
   (enable-javascript t)
   (enable-images t)))

;; 自定义键绑定
(define-key (find-input-context 'normal) "C-t" 'open)
(define-key (find-input-context 'normal) "C-w" 'close-buffer)
```

## REPL 使用

```lisp
;; 进入 REPL
mnyxt.exe --repl

;; 常用 REPL 命令
(help)                        # 显示帮助
(version)                     # 显示版本
(browser)                     # 获取当前浏览器
(window)                      # 获取当前窗口
(buffer)                      # 获取当前缓冲区
(buffers)                     # 列出所有缓冲区
(open "https://example.com")  # 打开 URL
(close)                       # 关闭当前缓冲区
(reload)                      # 重新加载
(back)                        # 后退
(forward)                     # 前进
(search "query")              # 搜索

;; 剪贴板命令
(clipboard-set-text "text")   # 设置剪贴板
(clipboard-get-text)          # 获取剪贴板
(copy-url-to-clipboard)       # 复制 URL

;; 下载命令
(download-status)             # 下载状态
(list-downloads)              # 列出下载

(quit)                        # 退出
```

## WebView2 使用

```lisp
;; 检查 WebView2 可用性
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

## 配置文件位置

- **Windows**: `%USERPROFILE%/AppData/Local/mnyxt/config.lisp`
- **Linux**: `~/.config/mnyxt/config.lisp`
- **macOS**: `~/Library/Application Support/mnyxt/config.lisp`

## 故障排除

### 无法启动 GUI
使用 `--headless` 模式运行，或使用 `--repl` 进行调试。

### 配置错误
删除或修复配置文件后重新启动。

### 内存不足
关闭一些缓冲区或使用 `(kill-all-buffers-except-current)` 命令。

## 版本信息

- **版本**: 0.2.0-dev
- **Lisp 实现**: SBCL 2.5.8
- **平台**: Windows 10/11
