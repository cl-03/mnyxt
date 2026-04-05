# mnyxt 开发教程

本教程将带你从零开始了解 mnyxt 浏览器的开发，逐步掌握其核心概念和架构。

---

## 目录

1. [前置知识](#1-前置知识)
2. [环境搭建](#2-环境搭建)
3. [第一个 Lisp 程序](#3-第一个-lisp-程序)
4. [理解包系统](#4-理解包系统)
5. [探索核心类](#5-探索核心类)
6. [编写自定义命令](#6-编写自定义命令)
7. [创建自定义模式](#7-创建自定义模式)
8. [使用 Hook 系统](#8-使用-hook-系统)
9. [下一步](#9-下一步)

---

## 1. 前置知识

### 1.1 Common Lisp 基础

在开始之前，建议具备以下知识：

- Lisp 基本语法（S-表达式、括号匹配）
- 函数定义（`defun`）
- 宏定义（`defmacro`）
- 变量绑定（`let`、`setq`）
- 控制结构（`if`、`cond`、`loop`）
- 列表操作（`car`、`cdr`、`cons`）

### 1.2 推荐学习资源

- [Practical Common Lisp](http://www.gigamonkeys.com/book/) - 免费在线书
- [Common Lisp HyperSpec](http://www.lispworks.com/documentation/HyperSpec/Front/index.htm) - 官方文档
- [Lisp Koans](https://github.com/google/lisp-koans) - 练习

---

## 2. 环境搭建

### 2.1 安装 SBCL

**Windows**:
```cmd
# 下载安装包
https://www.sbcl.org/platform.html

# 验证安装
sbcl --version
```

**Linux**:
```bash
sudo apt install sbcl  # Debian/Ubuntu
sudo dnf install sbcl  # Fedora
```

**macOS**:
```bash
brew install sbcl
```

### 2.2 安装 Quicklisp

```lisp
;; 1. 下载 Quicklisp
;; 访问 https://beta.quicklisp.org/quicklisp.lisp 并保存

;; 2. 安装
sbcl --load quicklisp.lisp \
     --eval "(quicklisp-quickstart:install)" \
     --eval "(ql:add-to-init-file)" \
     --quit

;; 3. 验证
sbcl
> (ql:quickload :alexandria)
```

### 2.3 克隆项目

```bash
git clone https://github.com/your-org/mnyxt.git
cd mnyxt
```

### 2.4 编译项目

```bash
# 编译
build.bat  # Windows
./build.sh # Linux/macOS

# 运行
build/mnyxt.exe
```

---

## 3. 第一个 Lisp 程序

### 3.1 启动 REPL

```bash
sbcl
```

### 3.2 基本操作

```lisp
;; 数学运算
(+ 1 2 3)           ; => 6
(* 2 3 4)           ; => 24

;; 字符串操作
(format nil "Hello, ~a!" "World")  ; => "Hello, World!"

;; 列表操作
(list 1 2 3)        ; => (1 2 3)
(mapcar #'1+ '(1 2 3)) ; => (2 3 4)

;; 定义函数
(defun greet (name)
  (format t "Hello, ~a!" name))

(greet "Lisp")      ; 输出：Hello, Lisp!

;; 退出
(quit)
```

---

## 4. 理解包系统

### 4.1 什么是包？

包（Package）是 Common Lisp 的命名空间机制，用于：

- 组织相关符号
- 控制符号的可见性
- 避免命名冲突

### 4.2 mnyxt 的包定义

查看 `source/package.lisp`:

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
  (:export
   ;; 核心类
   #:browser
   #:buffer
   #:window
   ;; ... 更多符号
   ))
```

### 4.3 使用包

```lisp
;; 进入 mnyxt 包
(in-package #:mnyxt)

;; 现在可以直接使用导出的符号
*browser*          ; 全局浏览器实例
*current-buffer*   ; 当前缓冲区

;; 返回 Common Lisp 包
(in-package #:common-lisp)

;; 使用限定名访问
mnyxt:*browser*
```

---

## 5. 探索核心类

### 5.1 CLOS 基础

Common Lisp Object System (CLOS) 支持：

- 多分派（multiple dispatch）
- 运行时类修改
- 方法组合

### 5.2 定义类

mnyxt 使用自定义的 `define-class` 宏：

```lisp
;; 简化的 Buffer 类定义
(define-class buffer ()
  ((id
    0
    :type unsigned-byte
    :documentation "Unique identifier.")
   (url
    (uri "")
    :type uri
    :documentation "Current URL.")
   (title
    ""
    :type string
    :documentation "Buffer title."))
  (:documentation "A buffer displays web content."))
```

### 5.3 创建实例

```lisp
(in-package #:mnyxt)

;; 创建缓冲区
(let ((buf (make-instance 'buffer)))
  (format t "Created buffer with ID: ~a~%" (slot-value buf 'id)))
```

### 5.4 访问槽

```lisp
;; 读取槽值
(slot-value buffer 'url)
(url buffer)  ; 访问器函数

;; 设置槽值
(setf (slot-value buffer 'url) (uri "https://example.com"))
(setf (url buffer) "https://example.com")
```

---

## 6. 编写自定义命令

### 6.1 命令系统简介

mnyxt 的命令系统允许你：

- 定义新的用户操作
- 绑定到键盘快捷键
- 在 REPL 中调用

### 6.2 定义命令

```lisp
(in-package #:mnyxt)

;; 简单命令
(define-command hello-world ()
  "Display a greeting."
  (echo-info "Hello, World!"))

;; 带参数的命令
(define-command open-site (site)
  "Open a predefined site."
  (let ((url (cond
               ((string= site "google") "https://google.com")
               ((string= site "github") "https://github.com")
               (t "https://example.com"))))
    (switch-to-buffer url)))

;; 带默认参数的命令
(define-command search (query &optional (engine "google"))
  "Search the web."
  (let ((url (format nil "https://~a.com/search?q=~a"
                     engine
                     (url-encode query))))
    (switch-to-buffer url)))
```

### 6.3 注册命令

`define-command` 宏会自动注册命令。

```lisp
;; 列出所有命令
(list-commands)

;; 查找命令
(find-command 'hello-world)

;; 执行命令
(execute-command 'hello-world)
(execute-command 'open-site "google")
```

### 6.4 绑定快捷键

```lisp
;; 在配置文件中
(define-configuration base-mode
  ((keymap (lambda (keyscheme)
             (bind-key "C-c h" 'hello-world keyscheme)
             (bind-key "C-c g" 'open-site keyscheme)))))
```

---

## 7. 创建自定义模式

### 7.1 模式系统简介

模式（Mode）定义了：

- 键盘快捷键集合
- 特定的行为规则
- 激活/禁用状态

### 7.2 定义模式

```lisp
(in-package #:mnyxt)

;; 从 base-mode 继承
(define-mode my-custom-mode (base-mode)
  ((keymap
    (let ((map (make-hash-table :test 'equal)))
      ;; 绑定快捷键
      (setf (gethash "C-c a" map) 'my-action)
      (setf (gethash "C-c b" map) 'my-other-action)
      map))
   (custom-setting
    "default value"
    :type string
    :documentation "A custom setting."))
  (:documentation "My custom browser mode."))
```

### 7.3 定义命令供模式使用

```lisp
(define-command my-action ()
  "Action for C-c a."
  (echo-info "My action executed!"))

(define-command my-other-action ()
  "Action for C-c b."
  (echo-info "My other action executed!"))
```

### 7.4 启用/禁用模式

```lisp
;; 在当前缓冲区启用模式
(enable-mode 'my-custom-mode (current-buffer))

;; 禁用模式
(disable-mode 'my-custom-mode (current-buffer))

;; 检查模式是否启用
(mode-enabled-p 'my-custom-mode (current-buffer))
```

### 7.5 自动启用模式

```lisp
;; 在配置文件中
(define-configuration buffer
  ((default-modes '(base-mode my-custom-mode))))
```

---

## 8. 使用 Hook 系统

### 8.1 Hook 系统简介

Hook 允许你在特定事件发生时执行自定义代码：

- 浏览器启动/退出
- 创建/删除窗口
- 创建/删除缓冲区
- 加载页面

### 8.2 添加 Hook 处理函数

```lisp
(in-package #:mnyxt)

;; 定义处理函数
(defun my-initialize-function (browser)
  (format t "Browser initialized!~%")
  (echo-info "Welcome to mnyxt!"))

(defun my-quit-function (browser)
  (format t "Browser quitting...~%")
  (save-session))

;; 添加到 Hook
(add-hook (slot-value browser 'browser-initialize-hook)
          #'my-initialize-function)

(add-hook (slot-value browser 'browser-quit-hook)
          #'my-quit-function)
```

### 8.3 使用 define-hook 宏

```lisp
;; 更简洁的方式
(define-hook browser-initialize
  (lambda (browser)
    (echo-info "Browser ready!")))
```

### 8.4 移除 Hook

```lisp
;; 移除特定处理函数
(remove-hook (slot-value browser 'browser-initialize-hook)
             #'my-initialize-function)

;; 清空所有处理函数
(clear-hook (slot-value browser 'browser-initialize-hook))
```

### 8.5 常见 Hook 点

```lisp
;; Browser Hooks
browser-initialize-hook   ; 浏览器初始化后
browser-quit-hook         ; 浏览器退出前
make-window-hook          ; 创建窗口后
delete-window-hook        ; 删除窗口后
make-buffer-hook          ; 创建缓冲区后
delete-buffer-hook        ; 删除缓冲区后

;; Buffer Hooks
buffer-load-hook          ; 加载页面后
buffer-delete-hook        ; 删除缓冲区前

;; Window Hooks
window-make-hook          ; 创建窗口后
window-set-buffer-hook    ; 设置缓冲区前
window-delete-hook        ; 删除窗口后
```

---

## 9. 下一步

### 9.1 深入阅读

- [源码解析文档](source-analysis.md) - 详细的代码分析
- [依赖库分析](dependencies.md) - 外部库说明
- [INSTALL.md](../INSTALL.md) - 安装指南

### 9.2 实践项目

尝试实现以下功能：

1. **书签管理器**: 扩展书签系统，添加文件夹功能
2. **广告拦截**: 使用 resource-hooks 拦截广告请求
3. **阅读模式**: 创建一个简化页面显示的模式
4. **会话管理**: 保存和恢复浏览器状态
5. **快捷键提示**: 显示当前可用的快捷键

### 9.3 贡献代码

1. Fork 仓库
2. 选择一个 issue
3. 编写代码
4. 提交 Pull Request

### 9.4 社区资源

- [GitHub Issues](https://github.com/your-org/mnyxt/issues) - 问题跟踪
- [GitHub Discussions](https://github.com/your-org/mnyxt/discussions) - 讨论区
- [Common Lisp Wiki](https://common-lisp.net/) - 语言参考

---

## 附录：常用代码片段

### 调试技巧

```lisp
;; 打印调试
(format t "DEBUG: ~a~%" value)

;; 查看对象结构
(describe object)

;; 列出包中所有符号
(do-external-symbols (s :mnyxt)
  (print s))

;; 查看方法
(print-methods (find-class 'buffer))
```

### 实用函数

```lisp
;; 获取所有缓冲区 URL
(defun list-buffer-urls ()
  (do-buffers (buf)
    (format t "~a: ~a~%" (title buf) (url buf))))

;; 查找特定 URL 的缓冲区
(defun find-buffer-by-url (url)
  (find-if (lambda (buf)
             (search url (render-uri (url buf))))
           (buffer-list)))

;; 刷新所有缓冲区
(defun refresh-all-buffers ()
  (do-buffers (buf)
    (reload-buffer buf)))
```

---

*祝你 Lisp 编程愉快！* 🎉
