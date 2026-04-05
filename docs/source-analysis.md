# mnyxt 源码解析

本文档提供 mnyxt 浏览器核心源码的详细解析，帮助开发者理解代码结构和设计思路。

---

## 目录结构

```
mnyxt/
├── source/                 # 源代码目录
│   ├── package.lisp        # 包定义 [核心]
│   ├── start.lisp          # 启动流程 [核心]
│   ├── utilities.lisp      # 工具函数
│   ├── types.lisp          # 类型定义
│   ├── conditions.lisp     # 条件系统
│   ├── concurrency.lisp    # 并发原语
│   ├── time.lisp           # 时间处理
│   ├── configuration.lisp  # 配置系统
│   ├── user-files.lisp     # 用户文件管理
│   ├── files.lisp          # 文件操作
│   ├── theme.lisp          # 主题系统
│   ├── renderer.lisp       # 渲染器接口
│   ├── buffer.lisp         # 缓冲区类 [核心]
│   ├── window.lisp         # 窗口类 [核心]
│   ├── browser.lisp        # 浏览器类 [核心]
│   ├── mode.lisp           # 模式系统 [核心]
│   ├── command.lisp        # 命令系统 [核心]
│   ├── input.lisp          # 输入处理
│   ├── keyscheme.lisp      # 键位方案
│   ├── hook.lisp           # Hook 系统 [核心]
│   ├── prompter.lisp       # 提示器
│   ├── prompt-buffer.lisp  # 提示缓冲区
│   ├── status.lisp         # 状态栏
│   ├── message.lisp        # 消息系统
│   ├── history.lisp        # 历史记录
│   └── dom.lisp            # DOM 操作
├── build/                  # 编译输出
│   └── mnyxt.exe           # Windows 可执行文件
├── build.lisp              # 编译脚本
└── mnyxt.asd               # ASDF 系统定义
```

---

## 1. package.lisp - 包系统

**文件位置**: `source/package.lisp`

**核心功能**: 定义 `mnyxt` 包及其导出符号

### 1.1 包定义结构

```lisp
(defpackage #:mnyxt
  (:documentation "Main package for mnyxt browser.")
  (:use #:common-lisp
        #:alexandria
        #:quri)
  (:shadow
   #:open
   #:close
   #:find
   #:position)
  (:export ...))
```

**关键点**:
- **使用 `:use`**: 引入 `common-lisp`、`alexandria`、`quri` 包
- **使用 `:shadow`**: 遮蔽 CL 标准符号，避免命名冲突
  - `open` - 被文件操作函数使用
  - `close` - 被资源关闭函数使用
  - `find` - 被查找函数使用
  - `position` - 被位置查找使用

### 1.2 导出符号分类

| 类别 | 符号数量 | 说明 |
|------|----------|------|
| 核心类 | 14 | browser, buffer, window, mode 等 |
| 全局状态 | 7 | *browser*, *current-buffer* 等 |
| 模式系统 | 7 | define-mode, enable-modes* 等 |
| 命令系统 | 7 | define-command, execute-command 等 |
| Hook 系统 | 14 | define-hook-type, run-hook 等 |
| 缓冲区操作 | 13 | make-buffer, load-url 等 |
| 窗口操作 | 10 | make-window, toggle-fullscreen 等 |
| 浏览器操作 | 10 | make-browser, quit 等 |
| 提示缓冲区 | 13 | prompt, make-prompt-buffer 等 |
| 主题系统 | 12 | define-theme, set-color 等 |
| 渲染器接口 | 33 | ffi-buffer-load, ffi-window-* 等 |
| 历史系统 | 21 | add-history-entry, search-history 等 |
| DOM 操作 | 22 | make-element, query-selector 等 |
| 输入处理 | 15 | define-keyscheme, bind-key 等 |
| 文件操作 | 24 | make-download, add-bookmark 等 |
| 并发原语 | 9 | make-channel, run-thread 等 |
| 条件系统 | 6 | mnyxt-condition, buffer-error 等 |

### 1.3 设计要点

1. **最小化 `:use`**: 只引入必要的包，减少符号冲突
2. **显式 `:export`**: 清晰定义公共 API
3. **符号遮蔽**: 处理与 CL 标准的命名冲突

---

## 2. start.lisp - 启动流程

**文件位置**: `source/start.lisp`

**核心功能**: 程序入口点、命令行解析、初始化流程

### 2.1 启动流程图

```
main()
├── parse-command-line()      ; 解析命令行参数
├── 检查 *show-help*          ; 显示帮助
├── 检查 *show-version*       ; 显示版本
└── initialize-mnyxt()        ; 初始化浏览器
    ├── ensure-directories()  ; 创建用户目录
    ├── initialize-history()  ; 初始化历史
    ├── initialize-bookmarks() ; 初始化书签
    ├── make-browser()        ; 创建浏览器实例
    ├── make-window()         ; 创建初始窗口
    └── 打开 URLs
        ├── REPL 模式 → repl-loop()
        └── 正常模式 → start-event-loop()
```

### 2.2 命令行参数解析

```lisp
(defun parse-command-line (args)
  "Parse command line arguments ARGS."
  (let ((options nil)
        (urls nil)
        (i 0)
        (len (length args)))
    (loop while (< i len)
          do
          (let ((arg (nth i args)))
            (cond
              ((string= arg "--help") (setf *show-help* t))
              ((string= arg "--version") (setf *show-version* t))
              ((string= arg "--headless") (setf *headless-mode* t))
              ((string= arg "--repl") (setf *repl-mode* t))
              ...))))
```

**支持的参数**:

| 参数 | 变量 | 说明 |
|------|------|------|
| `-h, --help` | *show-help* | 显示帮助 |
| `-v, --version` | *show-version* | 显示版本 |
| `-c, --config FILE` | *config-file-override* | 配置文件 |
| `-p, --profile NAME` | *profile* | 用户配置 |
| `--headless` | *headless-mode* | 无头模式 |
| `--repl` | *repl-mode* | REPL 模式 |
| `--no-config` | *config-file-override* = :none | 不加载配置 |
| `--debug` | *headless-p* | 调试模式 |

### 2.3 初始化流程

```lisp
(defun initialize-mnyxt (&key
                         (headless-p *headless-mode*)
                         (repl-p *repl-mode*)
                         (config-file *config-file-override*))
  ;; 1. 设置全局标志
  (setf *headless-p* headless-p)
  (setf *run-from-repl-p* repl-p)
  
  ;; 2. 初始化用户目录
  (ensure-directories)
  
  ;; 3. 初始化持久化数据
  (initialize-history)
  (initialize-bookmarks)
  
  ;; 4. 创建浏览器实例
  (let ((browser (make-browser :headless-p headless-p
                               :profile-name *profile*)))
    ;; 5. 加载用户配置
    (when (pathnamep config-file)
      (load-user-config browser))
    
    ;; 6. 创建初始窗口
    (unless headless-p
      (make-window :browser browser))
    browser))
```

### 2.4 REPL 循环

```lisp
(defun repl-loop (&optional (browser *browser*))
  "Run a REPL loop for interacting with the browser."
  (loop
    (format t "~&mnyxt> ")
    (finish-output)
    (let ((input (read-line *standard-input* nil)))
      (when (member input '("quit" "exit") :test #'string=)
        (return))
      (handler-case
          (let ((result (eval (read-from-string input))))
            (when result (format t "~&=> ~a~%" result)))
        (error (e)
          (format t "~&Error: ~a~%" e))))))
```

### 2.5 事件循环

```lisp
(defun start-event-loop (&optional (browser *browser*))
  "Start the main event loop."
  (setf *event-loop-running* t)
  (loop while *event-loop-running*
        do
        (sleep 0.1)
        (process-events browser)))
```

**注意**: 当前实现是桩代码，完整版本应集成 GTK 的 `gtk:main`。

---

## 3. browser.lisp - 浏览器类

**文件位置**: `source/browser.lisp`

**核心功能**: 浏览器顶层对象，管理窗口和缓冲区

### 3.1 Browser 类定义

```lisp
(define-class browser ()
  ((windows
    nil
    :type (list-of window)
    :documentation "List of all windows.")
   (buffers
    nil
    :type (list-of buffer)
    :documentation "List of all buffers.")
   (last-active-window
    nil
    :type (or null window)
    :documentation "The last active window.")
   (last-active-buffer
    nil
    :type (or null buffer)
    :documentation "The last active buffer.")
   (proxy-settings
    (make-hash-table)
    :type hash-table
    :documentation "Proxy configuration settings.")
   (resource-hooks
    (make-instance 'hook-resource)
    :type hook
    :documentation "Hooks for resource loading.")
   ;; Hook 槽
   (browser-initialize-hook ...)
   (browser-quit-hook ...)
   (make-window-hook ...)
   (delete-window-hook ...)
   (make-buffer-hook ...)
   (delete-buffer-hook ...))
  (:documentation "The browser object managing windows and buffers."))
```

### 3.2 全局浏览器实例

```lisp
(defvar *browser* nil
  "The current browser instance.")
```

所有浏览器操作都可以通过这个全局实例进行。

### 3.3 核心 API

#### 创建浏览器

```lisp
(defun make-browser (&key
                     (headless-p *headless-p*)
                     (profile-name "default"))
  (let ((browser (make-instance 'browser)))
    (setf *browser* browser)          ; 设置全局实例
    (ensure-directories)              ; 初始化目录
    (load-user-config)                ; 加载配置
    (run-hook browser-initialize-hook browser)
    browser))
```

#### 退出浏览器

```lisp
(defun quit (&optional (browser *browser*))
  (when browser
    (run-hook browser-quit-hook browser)
    (dolist (window (slot-value browser 'windows))
      (delete-window window))
    (setf *browser* nil))
  (uiop:quit))
```

### 3.4 窗口管理

```lisp
;; 创建窗口
(defun make-window (&key (browser *browser*) (buffer nil))
  (let ((window (window-make browser)))
    (let ((buffer (or buffer (make-buffer :browser browser))))
      (ffi-window-set-buffer window buffer))
    (run-hook make-window-hook browser window)
    window))

;; 删除窗口
(defun delete-window (window &optional (browser *browser*))
  (when browser
    (run-hook delete-window-hook browser window))
  (setf *window-list* (remove window *window-list*))
  (when (eq *current-window* window)
    (setf *current-window* (first *window-list*)))
  (ffi-window-delete window)
  window))
```

### 3.5 缓冲区管理

```lisp
;; 创建缓冲区
(defun make-buffer (&key
                    (url "about:blank")
                    (browser *browser*)
                    (load-url-p t))
  (let ((buffer (make-instance 'buffer :url (uri url))))
    (push buffer (slot-value browser 'buffers))
    (push buffer *buffer-list*)
    ;; 初始化默认模式
    (dolist (mode-symbol (slot-value buffer 'default-modes))
      (enable-mode mode-symbol buffer))
    ;; 加载 URL
    (when load-url-p
      (load-url buffer url))
    (run-hook make-buffer-hook browser buffer)
    buffer))

;; 切换缓冲区
(defun switch-to-buffer (buffer-or-name &optional (window (current-window)))
  (let ((buffer (cond
                  ((buffer-p buffer-or-name) buffer-or-name)
                  ((stringp buffer-or-name)
                   (or (find-buffer-by-name buffer-or-name)
                       (make-buffer :url buffer-or-name)))
                  (t (error "Invalid buffer specifier: ~a" buffer-or-name)))))
    (ffi-window-set-buffer window buffer)
    buffer))
```

### 3.6 迭代宏

```lisp
(defmacro do-buffers ((var &optional (browser '*browser*)) &body body)
  "Iterate over all buffers in BROWSER."
  `(dolist (,var (list-buffers ,browser)) ,@body))

(defmacro do-windows ((var &optional (browser '*browser*)) &body body)
  "Iterate over all windows in BROWSER."
  `(dolist (,var (list-windows ,browser)) ,@body))
```

**使用示例**:
```lisp
(do-buffers (buf)
  (format t "Buffer: ~a~%" (title buf)))
```

---

## 4. buffer.lisp - 缓冲区类

**文件位置**: `source/buffer.lisp`

**核心功能**: 内容显示和导航的基本单位

### 4.1 Buffer 类定义

```lisp
(define-class buffer ()
  ((id
    0
    :type unsigned-byte
    :documentation "Unique identifier for a buffer.")
   (url
    (uri "")
    :type uri
    :documentation "Current URL of the buffer.")
   (title
    ""
    :type string
    :documentation "Title of the buffer.")
   (loading-p
    nil
    :type boolean
    :documentation "Whether the buffer is currently loading.")
   (last-access
    (now)
    :type timestamp
    :documentation "Timestamp when the buffer was last accessed.")
   (zoom
    100
    :type integer
    :documentation "Zoom level as a percentage.")
   (history
    (make-array 100 :fill-pointer 0 :adjustable t)
    :type vector
    :documentation "Navigation history.")
   (history-index
    -1
    :type integer
    :documentation "Current position in history.")
   (modes
    nil
    :type (list-of mode)
    :documentation "List of mode instances.")
   (default-modes
    '(base-mode)
    :type (list-of symbol)
    :documentation "Default modes to instantiate on buffer creation.")
   (buffer-delete-hook
    (make-instance 'hook-buffer)
    :type hook
    :documentation "Hook run before buffer deletion."))
  (:documentation "A buffer is the fundamental unit of displayed content."))
```

### 4.2 ID 生成

```lisp
(defvar *buffer-id-counter* 0)

(defun new-buffer-id ()
  "Generate a new unique buffer ID."
  (incf *buffer-id-counter*))

(defmethod initialize-instance :after ((buffer buffer) &key)
  (setf (slot-value buffer 'id) (new-buffer-id)))
```

### 4.3 历史记录

```lisp
(defmethod add-history ((buffer buffer) url title)
  (let* ((history (slot-value buffer 'history))
         (index (slot-value buffer 'history-index)))
    ;; 如果不在历史末尾，删除前进历史
    (when (< index (1- (fill-pointer history)))
      (setf (fill-pointer history) (1+ index)))
    ;; 添加新条目
    (vector-push-extend (list :url url :title title :time (now)) history)
    (setf (slot-value buffer 'history-index) (1- (fill-pointer history)))))

(defmethod history-backwards ((buffer buffer))
  (when (> index 0)
    (decf (slot-value buffer 'history-index))
    (let ((entry (aref history index)))
      (when entry
        (load-url buffer (getf entry :url))))))

(defmethod history-forwards ((buffer buffer))
  (when (< index (1- (fill-pointer history)))
    (incf (slot-value buffer 'history-index))
    (let ((entry (aref history index)))
      (when entry
        (load-url buffer (getf entry :url))))))
```

### 4.4 模式管理

```lisp
(defmethod enable-mode ((mode-symbol symbol) buffer)
  "Enable mode specified by MODE-SYMBOL on BUFFER."
  (let ((mode (make-instance mode-symbol :buffer buffer)))
    (enable mode)
    (pushnew mode (slot-value buffer 'modes) :test #'eq)))

(defmethod disable-mode ((mode-symbol symbol) buffer)
  (let ((mode (find-if (lambda (m)
                         (eq (class-name (class-of m)) mode-symbol))
                       (slot-value buffer 'modes))))
    (when mode
      (disable mode)
      (setf (slot-value buffer 'modes)
            (remove mode (slot-value buffer 'modes))))))
```

### 4.5 URL 加载

```lisp
(defun load-url (buffer url)
  (let ((url (if (uri-p url) url (uri url))))
    (setf (slot-value buffer 'url) url)
    (setf (slot-value buffer 'loading-p) t)
    (setf (slot-value buffer 'title) (render-uri url))
    ;; 添加到历史
    (add-history buffer url (render-uri url))
    ;; 调用 FFI 加载
    (ffi-buffer-load buffer url)))
```

---

## 5. window.lisp - 窗口类

**文件位置**: `source/window.lisp`

**核心功能**: 显示缓冲区的视图

### 5.1 Window 类定义

```lisp
(define-class window ()
  ((id
    0
    :type unsigned-byte
    :documentation "Unique identifier for a window.")
   (active-buffer
    nil
    :type (or null buffer)
    :documentation "The current buffer of the window.")
   (active-prompt-buffers
    nil
    :type (list-of prompt-buffer)
    :documentation "Stack of active prompt buffers.")
   (prompt-buffer-ready-channel
    nil
    :documentation "Channel for waiting on prompt buffer availability.")
   (fullscreen-p
    nil
    :type boolean
    :documentation "Whether the window is in fullscreen mode.")
   (maximized-p
    nil
    :type boolean
    :documentation "Whether the window is maximized.")
   (status-buffer
    nil
    :type (or null status-buffer)
    :documentation "The status buffer for this window.")
   (message-buffer
    nil
    :type (or null message-buffer)
    :documentation "The message buffer for this window.")
   ;; Hook 槽
   (window-make-hook ...)
   (window-set-buffer-hook ...)
   (window-delete-hook ...))
  (:documentation "A window is a view where buffers are displayed."))
```

### 5.2 窗口创建

```lisp
(defun window-make (&optional (browser *browser*))
  (let ((window (make-instance 'window :browser browser)))
    (push window *window-list*)
    (setf (current-window) window)
    (run-hook window-make-hook window)
    window))
```

### 5.3 缓冲区设置

```lisp
(defun ffi-window-set-buffer (window buffer &key (focus t))
  (run-hook window-set-buffer-hook window buffer)
  (setf (slot-value window 'active-buffer) buffer)
  (when focus
    (setf (current-buffer) buffer))
  (set-window-title window))

(defun set-window-title (&optional (window (current-window)))
  (let ((buffer (slot-value window 'active-buffer)))
    (when buffer
      (format t "~&[WINDOW ~a] Title: ~a~%"
              (slot-value window 'id)
              (format nil "~a - mnyxt" (title buffer))))))
```

### 5.4 提示缓冲区栈

```lisp
(defun push-prompt-buffer (prompt-buffer &optional (window (current-window)))
  (push prompt-buffer (slot-value window 'active-prompt-buffers))
  (chan! (slot-value window 'prompt-buffer-ready-channel) prompt-buffer))

(defun pop-prompt-buffer (&optional (window (current-window)))
  (let ((prompt-buffers (slot-value window 'active-prompt-buffers)))
    (when prompt-buffers
      (pop (slot-value window 'active-prompt-buffers))
      (chan? (slot-value window 'prompt-buffer-ready-channel) 0)
      (when (slot-value window 'active-prompt-buffers)
        (show-prompt-buffer (first (slot-value window 'active-prompt-buffers)))))))
```

### 5.5 窗口状态

```lisp
(defun toggle-fullscreen (&optional (window (current-window)))
  (setf (slot-value window 'fullscreen-p)
        (not (slot-value window 'fullscreen-p)))
  (if (slot-value window 'fullscreen-p)
      (ffi-window-fullscreen window)
      (ffi-window-unfullscreen window)))

(defun toggle-maximize (&optional (window (current-window)))
  (setf (slot-value window 'maximized-p)
        (not (slot-value window 'maximized-p)))
  (if (slot-value window 'maximized-p)
      (ffi-window-maximize window)
      (ffi-window-unmaximize window)))
```

---

## 6. hook.lisp - Hook 系统

**文件位置**: `source/hook.lisp`

**核心功能**: 事件驱动的 Hook 系统实现

### 6.1 Hook 类定义

```lisp
(define-class hook ()
  ((handlers
    nil
    :type (list-of function)
    :documentation "List of handler functions.")
   (hook-type
    nil
    :type (or null symbol)
    :documentation "Type marker for the hook.")
   (hook-documentation
    ""
    :type string
    :documentation "Documentation string for the hook."))
  (:documentation "A hook is a list of functions to be run on an event."))
```

### 6.2 Hook 操作

```lisp
;; 添加处理函数
(defun add-hook (hook function)
  (with-slots (handlers) hook
    (pushnew function handlers :test #'equal)))

;; 移除处理函数
(defun remove-hook (hook function)
  (with-slots (handlers) hook
    (setf handlers (remove function handlers))))

;; 运行 Hook
(defun run-hook (hook &rest args)
  (let ((results nil))
    (with-slots (handlers) hook
      (dolist (handler handlers results)
        (let ((result (apply handler args)))
          (push result results))))))
```

### 6.3 定义 Hook 类型

```lisp
(defmacro define-hook-type (name documentation)
  "Define a new hook type."
  `(progn
     (export-always ',name)
     (setf (get ',name 'hook-type-documentation) ,documentation)
     ',name))

;; 使用示例
(define-hook-type hook-browser
  "Hook that runs on browser events.")
```

### 6.4 Handler 函数

```lisp
(defstruct handler
  "A handler for a hook."
  function
  (once-p nil)  ; 是否只执行一次
  (priority 0)) ; 优先级

(defun enable-handler (handler hook &key (priority 0))
  "Add handler to hook with priority."
  (setf (handler-priority handler) priority)
  (add-hook hook (handler-function handler)))
```

### 6.5 Hook 运行变体

```lisp
;; 运行直到失败
(defun run-hook-until-failure (hook &rest args)
  (with-slots (handlers) hook
    (dolist (handler handlers)
      (let ((result (apply handler args)))
        (unless result (return result))))))

;; 运行直到成功
(defun run-hook-until-success (hook &rest args)
  (with-slots (handlers) hook
    (dolist (handler handlers)
      (let ((result (apply handler args)))
        (when result (return result))))))
```

---

## 7. command.lisp - 命令系统

**文件位置**: `source/command.lisp`

**核心功能**: 用户命令定义和执行

### 7.1 Command 类定义

```lisp
(define-class command ()
  ((name
    nil
    :type symbol
    :documentation "Name of the command.")
   (command-function
    nil
    :type function
    :documentation "Function to call to execute the command.")
   (arguments
    nil
    :type list
    :documentation "List of command arguments.")
   (command-documentation
    nil
    :type (or null string)
    :documentation "Documentation string for the command."))
  (:documentation "A command is a user-invokable action."))
```

### 7.2 定义命令

```lisp
(defmacro define-command (name arglist &body body)
  "Define a new command."
  (let ((docstring (when (stringp (car body)) (pop body)))
        (arg-specs nil)
        (lambda-list nil)
        (internal-name (intern (format nil "CMD-~A" (symbol-name name)))))
    
    ;; 解析参数列表
    (dolist (arg arglist)
      (if (symbolp arg)
          (progn
            (push arg lambda-list)
            (push (list arg :type 'string) arg-specs))
          (progn
            (push (car arg) lambda-list)
            (push arg arg-specs))))
    
    ;; 生成内部函数并注册命令
    `(progn
       (defun ,internal-name ,(nreverse lambda-list)
         ,docstring
         ,@body-start)
       (register-command
        (make-instance 'command
                       :name ',name
                       :command-function #',internal-name
                       :arguments ',(nreverse arg-specs)
                       :command-documentation ,docstring))
       ',name)))
```

### 7.3 命令注册

```lisp
(defvar *command-table* (make-hash-table :test 'eq)
  "Global command registry.")

(defun register-command (command)
  (setf (gethash (command-name command) *command-table*) command))

(defun find-command (name)
  (gethash name *command-table*))

(defun list-commands ()
  (loop for cmd being the hash-values of *command-table*
        collect cmd))
```

### 7.4 执行命令

```lisp
(defun execute-command (name &rest args)
  "Execute a command by name."
  (let ((command (find-command name)))
    (if command
        (apply (command-function command) args)
        (error "Unknown command: ~a" name))))
```

### 7.5 内置命令示例

```lisp
(define-command open (url)
  "Open URL in a new buffer."
  (make-buffer :url url))

(define-command quit ()
  "Quit mnyxt."
  (quit))

(define-command switch-to-buffer (buffer-name)
  "Switch to buffer by name."
  (switch-to-buffer buffer-name))
```

---

## 8. mode.lisp - 模式系统

**文件位置**: `source/mode.lisp`

**核心功能**: 键盘模式和键位绑定

### 8.1 Mode 类定义

```lisp
(define-class mode ()
  ((name
    nil
    :type symbol
    :documentation "Name of the mode.")
   (active-p
    nil
    :type boolean
    :documentation "Whether the mode is active.")
   (keymap
    (make-hash-table :test 'equal)
    :type hash-table
    :documentation "Key bindings for this mode.")
   (enabled-hooks
    (make-instance 'hook-mode)
    :type hook
    :documentation "Hook run when mode is enabled.")
   (disabled-hooks
    (make-instance 'hook-mode)
    :type hook
    :documentation "Hook run when mode is disabled."))
  (:documentation "A mode defines a set of keybindings and behaviors."))
```

### 8.2 定义模式

```lisp
(defmacro define-mode (name (parent) &body body)
  "Define a new mode class."
  `(define-class ,name ,(if (eq parent t)
                            '(mode)
                            `(,parent))
     ,@body
     (:export-class-name-p t)
     (:export-accessor-names-p t)))

;; 使用示例
(define-mode base-mode ()
  ((keymap
    (let ((map (make-hash-table :test 'equal)))
      (setf (gethash "C-g" map) 'abort-current-input)
      map))))
```

### 8.3 模式启用/禁用

```lisp
(defun enable (mode)
  (setf (mode-active-p mode) t)
  (run-hook (mode-enabled-hooks mode) mode))

(defun disable (mode)
  (setf (mode-active-p mode) nil)
  (run-hook (mode-disabled-hooks mode) mode))

(defun enable-mode (mode-symbol buffer)
  (let ((mode (make-instance mode-symbol :buffer buffer)))
    (enable mode)
    (pushnew mode (buffer-modes buffer) :test #'eq)))
```

### 8.4 键位查找

```lisp
(defun lookup-key (mode key)
  "Lookup key binding in mode's keymap."
  (gethash key (mode-keymap mode)))

(defun find-active-keymap (buffer)
  "Collect all active mode keymaps."
  (loop for mode in (buffer-modes buffer)
        when (mode-active-p mode)
        collect (mode-keymap mode)))
```

---

## 9. dom.lisp - DOM 操作

**文件位置**: `source/dom.lisp`

**核心功能**: DOM 树表示和操作

### 9.1 DOM 节点类

```lisp
(define-class dom-node ()
  ((node-type
    :element
    :type (member :element :text :comment :document)
    :documentation "Type of the node.")
   (tag-name
    nil
    :type (or null string)
    :documentation "Tag name for element nodes.")
   (attributes
    (make-hash-table :test 'equal)
    :type hash-table
    :documentation "Attributes for element nodes.")
   (children
    nil
    :type (list-of dom-node)
    :documentation "Child nodes.")
   (parent
    nil
    :type (or null dom-node)
    :documentation "Parent node.")
   (text-content
    nil
    :type (or null string)
    :documentation "Text content for text nodes."))
  (:documentation "A node in the DOM tree."))
```

### 9.2 节点创建

```lisp
(defun make-element (tag-name &rest attributes)
  "Create an element node."
  (let ((element (make-instance 'dom-node
                                :node-type :element
                                :tag-name tag-name)))
    (loop for (key value) on attributes by #'cddr
          do (setf (gethash key (dom-node-attributes element)) value))
    element))

(defun make-text-node (text)
  "Create a text node."
  (make-instance 'dom-node
                 :node-type :text
                 :text-content text))
```

### 9.3 树操作

```lisp
(defun append-child (parent child)
  (setf (dom-node-children parent)
        (append (dom-node-children parent) (list child)))
  (setf (dom-node-parent child) parent)
  child)

(defun remove-child (parent child)
  (setf (dom-node-children parent)
        (remove child (dom-node-children parent)))
  (setf (dom-node-parent child) nil)
  child)
```

### 9.4 查询方法

```lisp
(defun get-element-by-id (node id)
  "Find element by ID attribute."
  (cond
    ((and (eq (dom-node-type node) :element)
          (string= (get-attribute node "id") id))
     node)
    (t
     (some (lambda (child) (get-element-by-id child id))
           (dom-node-children node)))))

(defun query-selector (node selector)
  "CSS selector query (simplified)."
  ;; 简化实现，完整版应使用 CSS 选择器解析库
  (get-element-by-id node selector))
```

### 9.5 HTML 解析

```lisp
(defun parse-html (html-string)
  "Parse HTML string into DOM tree."
  ;; 简化实现
  (let ((document (make-instance 'dom-node :node-type :document)))
    ;; 实际实现需要完整的 HTML 解析器
    document))

(defun render-html (node &optional (stream *standard-output*))
  "Render DOM node as HTML string."
  (cond
    ((eq (dom-node-type node) :element)
     (format stream "<~a" (dom-node-tag-name node))
     (maphash (lambda (name value)
                (format stream " ~a=\"~a\"" name value))
              (dom-node-attributes node))
     (if (dom-node-children node)
         (progn
           (format stream ">")
           (dolist (child (dom-node-children node))
             (render-html child stream))
           (format stream "</~a>" (dom-node-tag-name node)))
         (format stream "/>")))
    ((eq (dom-node-type node) :text)
     (format stream "~a" (dom-node-text-content node)))))
```

---

## 10. 其他核心文件概述

### 10.1 utilities.lisp - 工具函数

- `export-always` - 导出符号并声明 inline
- `string-empty-p` - 字符串是否为空
- `ensure-list` - 确保值是列表

### 10.2 types.lisp - 类型定义

- `url-designator` - URL 标识符类型
- `maybe` - 可选类型
- `list-of` - 列表类型约束

### 10.3 conditions.lisp - 条件系统

- `mnyxt-condition` - 基础条件类
- `mnyxt-error` - 错误类
- `buffer-error` - 缓冲区错误
- `window-error` - 窗口错误

### 10.4 concurrency.lisp - 并发原语

- `make-channel` - 创建通道
- `chan!` - 发送消息
- `chan?` - 接收消息
- `run-thread` - 创建线程

### 10.5 configuration.lisp - 配置系统

- `define-configuration` - 定义配置
- `load-user-config` - 加载用户配置
- `config-directory` - 配置目录

### 10.6 theme.lisp - 主题系统

- `define-theme` - 定义主题
- `set-color` - 设置颜色
- `set-font` - 设置字体
- `generate-css` - 生成 CSS

### 10.7 history.lisp - 历史记录

- `add-history-entry` - 添加历史
- `search-history` - 搜索历史
- `delete-history-by-date` - 按日期删除

### 10.8 input.lisp / keyscheme.lisp - 输入处理

- `define-keyscheme` - 定义键位方案
- `bind-key` - 绑定键
- `handle-key-event` - 处理按键

### 10.9 prompter.lisp / prompt-buffer.lisp - 提示系统

- `prompt` - 显示提示
- `make-prompt-buffer` - 创建提示缓冲区
- `prompt-for-string` - 字符串输入

### 10.10 status.lisp - 状态栏

- `status-buffer-show` - 显示状态栏
- `generate-status-line` - 生成状态行

### 10.11 message.lisp - 消息系统

- `message` - 显示消息
- `echo-info` - 信息消息
- `echo-error` - 错误消息

---

## 11. 架构设计原则

### 11.1 分层架构

```
┌─────────────────────────────────────────┐
│           User Interface Layer          │
│  (prompter, status, message, theme)     │
├─────────────────────────────────────────┤
│           Application Layer             │
│  (browser, window, buffer, mode)        │
├─────────────────────────────────────────┤
│           Core Services Layer           │
│  (command, hook, input, history)        │
├─────────────────────────────────────────┤
│           Infrastructure Layer          │
│  (concurrency, types, conditions, dom)  │
└─────────────────────────────────────────┘
```

### 11.2 设计模式

1. **Observer 模式**: Hook 系统实现事件通知
2. **Strategy 模式**: Mode 系统实现可插拔行为
3. **Command 模式**: Command 系统封装用户操作
4. **Composite 模式**: DOM 树结构
5. **Singleton 模式**: 全局 *browser* 实例

### 11.3 数据流

```
用户输入 → input.lisp → keyscheme.lisp
                      ↓
                    command.lisp → execute
                      ↓
                    browser.lisp → update state
                      ↓
                    ffi-* → renderer (GTK)
```

### 11.4 扩展性设计

1. **Hook 系统**: 允许外部代码注入行为
2. **Mode 系统**: 可定义自定义模式
3. **Command 系统**: 可扩展用户命令
4. **FFI 接口**: 可替换渲染后端

---

## 12. 开发指南

### 12.1 添加新功能

1. 确定功能所属层级
2. 在相应文件中添加代码
3. 在 `package.lisp` 中导出符号
4. 编写测试
5. 更新文档

### 12.2 调试技巧

```lisp
;; 启用调试输出
(setf *headless-p* t)

;; 查看 Hook 内容
(slot-value *browser* 'browser-initialize-hook)

;; 列出所有命令
(list-commands)

;; 查看缓冲区状态
(do-buffers (buf)
  (format t "~a: ~a~%" (title buf) (url buf)))
```

### 12.3 性能优化

1. 使用哈希表加速查找
2. 延迟加载大型数据结构
3. 使用通道进行异步处理
4. 避免频繁的 consing

---

## 附录：文件行数统计

| 文件 | 行数 | 类别 |
|------|------|------|
| package.lisp | 397 | 包定义 |
| start.lisp | 358 | 启动流程 |
| browser.lisp | 342 | 核心类 |
| buffer.lisp | 213 | 核心类 |
| window.lisp | 233 | 核心类 |
| hook.lisp | ~200 | Hook 系统 |
| command.lisp | ~250 | 命令系统 |
| mode.lisp | ~180 | 模式系统 |
| dom.lisp | ~550 | DOM 操作 |
| 其他文件 | ~2000 | 辅助功能 |
| **总计** | **~4000** | |

---

*最后更新：2026-04-05*
