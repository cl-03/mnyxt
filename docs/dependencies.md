# mnyxt 依赖库分析

本文档详细分析 mnyxt 浏览器项目所依赖的外部库及其作用。

## 依赖列表

mnyxt 的 ASDF 系统定义文件 (`mnyxt.asd`) 中声明了以下依赖：

```lisp
:depends-on (#:alexandria
             #:closer-mop
             #:bordeaux-threads
             #:quri
             #:str
             #:local-time
             #:uiop
             #:asdf)
```

---

## 各依赖库详解

### 1. Alexandria

**Quicklisp 名称**: `:alexandria`

**官方仓库**: https://gitlab.common-lisp.net/alexandria/alexandria

**作用**: 通用工具函数库

Alexandria 是 Common Lisp 社区维护的标准工具函数库，提供了大量实用的辅助函数。

**mnyxt 中的使用**:
- `alexandria:define-constant` - 定义常量
- `alexandria:when-let` - 条件绑定
- `alexandria:if-let` - 条件表达式
- `alexandria:once-only` - 宏工具，确保表达式只计算一次
- `alexandria:with-gensyms` - 生成临时符号
- `alexandria:copy-list` - 列表复制
- `alexandria:first-thing` - 获取第一个元素

**安装**:
```lisp
(ql:quickload :alexandria)
```

---

### 2. Closer MOP

**Quicklisp 名称**: `:closer-mop`

**官方仓库**: https://github.com/pcostell/closer-mop

**作用**: CLOS/MOP 兼容性层

Closer MOP 提供了跨实现的 Metaobject Protocol (MOP) 支持，使得在不同 Common Lisp 实现之间可以编写可移植的元对象协议代码。

**mnyxt 中的使用**:
- 支持 `define-class` 宏的实现
- 提供类元对象访问函数
- 支持槽定义和访问器操作

**核心功能**:
```lisp
;; 类操作
(class-name class)
(class-direct-superclasses class)
(class-slots class)

;; 槽操作
(slot-definition-name slot)
(slot-definition-initform slot)
(slot-definition-type slot)
```

**安装**:
```lisp
(ql:quickload :closer-mop)
```

---

### 3. Bordeaux Threads

**Quicklisp 名称**: `:bordeaux-threads`

**官方仓库**: https://gitlab.common-lisp.net/bordeaux-threads/bordeaux-threads

**作用**: 跨平台线程抽象库

Bordeaux Threads 提供了统一的线程 API，屏蔽了不同 Lisp 实现之间的线程系统差异。

**mnyxt 中的使用**:
- 创建后台线程加载资源
- 实现并发缓冲区操作
- 线程同步和通信

**核心 API**:
```lisp
;; 线程创建
(bt:make-thread #'function :name "thread-name")

;; 线程同步
(bt:make-lock)
(bt:with-lock-held (lock) ...)

;; 条件变量
(bt:make-condition-variable)
(bt:condition-wait cv lock)
(bt:condition-notify cv)

;; 通道（来自 calispel/自实现）
(make-channel)
(chan! channel value)  ; 发送
(chan? channel timeout) ; 接收
```

**安装**:
```lisp
(ql:quickload :bordeaux-threads)
```

---

### 4. QURI (URI Library)

**Quicklisp 名称**: `:quri`

**官方仓库**: https://github.com/fukamachi/quri

**作用**: URI 解析和构造库

Quri 是一个快速、符合 RFC 3986 标准的 URI 处理库。

**mnyxt 中的使用**:
- 解析用户输入的 URL
- 构造完整的 URL
- URL 验证和标准化

**核心 API**:
```lisp
;; URI 解析
(quri:uri "https://example.com/path?query=1")

;; 访问组件
(uri-scheme uri)    ; => "https"
(uri-host uri)      ; => "example.com"
(uri-path uri)      ; => "/path"
(uri-query uri)     ; => "query=1"

;; URI 构造
(make-uri :scheme "https" :host "example.com" :path "/")

;; 渲染
(render-uri uri)    ; => "https://example.com/"
```

**在 mnyxt 中的使用示例**:
```lisp
;; buffer.lisp
(defun load-url (buffer url)
  (let ((url (if (uri-p url) url (uri url))))
    (setf (slot-value buffer 'url) url)
    ...))
```

**安装**:
```lisp
(ql:quickload :quri)
```

---

### 5. Str (String Utilities)

**Quicklisp 名称**: `:str`

**官方仓库**: https://github.com/vindarel/cl-str

**作用**: 字符串处理工具库

Str 提供了现代化的字符串操作 API。

**mnyxt 中的使用**:
- 字符串修剪和清理
- 字符串分割和连接
- 字符串搜索和替换

**核心 API**:
```lisp
;; 修剪
(str:trim "  hello  ")      ; => "hello"
(str:trim-left "  hello")
(str:trim-right "hello  ")

;; 分割
(str:split "," "a,b,c")     ; => ("a" "b" "c")
(str:lines "line1\nline2")  ; => ("line1" "line2")

;; 连接
(str:join ", " '("a" "b" "c")) ; => "a, b, c"

;; 其他
(str:starts-with-p "http" "https://...")
(str:ends-with-p ".com" url)
(str:contains-p "hello" "world")
(str:replace-all " " "-" "hello world")
```

**安装**:
```lisp
(ql:quickload :str)
```

---

### 6. Local-Time

**Quicklisp 名称**: `:local-time`

**官方仓库**: https://gitlab.common-lisp.net/local-time/local-time

**作用**: 时间和日期处理库

Local-Time 提供了丰富的日期时间操作功能。

**mnyxt 中的使用**:
- 记录页面访问时间戳
- 历史记录的时间排序
- 时间格式化显示

**核心 API**:
```lisp
;; 当前时间
(local-time:now)

;; 时间戳操作
(timestamp< ts1 ts2)
(timestamp> ts1 ts2)
(timestamp<= ts1 ts2)

;; 时间格式化
(format-timestring nil (now))  ; => "20260405T103000"

;; 时间计算
(local-time:+ timestamp duration)
(local-time:- timestamp duration)
```

**在 mnyxt 中的使用示例**:
```lisp
;; time.lisp
(defun now ()
  "Return current timestamp."
  (local-time:now))

;; history.lisp
(defun delete-history-by-date (start-date end-date)
  (remove-if (lambda (entry)
               (let ((time (getf entry :time)))
                 (and (<= start-date time)
                      (<= time end-date))))
             *history-list*))
```

**安装**:
```lisp
(ql:quickload :local-time)
```

---

### 7. UIOP (User Interaction Operating System)

**Quicklisp 名称**: `:uiop` (随 ASDF 一起提供)

**官方仓库**: https://gitlab.common-lisp.net/asdf/asdf

**作用**: 跨平台操作系统接口

UIOP 提供了文件操作、进程执行、路径处理等系统级功能。

**mnyxt 中的使用**:
- 文件和目录操作
- 路径名处理
- 应用程序退出

**核心 API**:
```lisp
;; 文件操作
(uiop:file-exists-p path)
(uiop:directory-exists-p path)
(uiop:ensure-directories-exist path)
(uiop:read-file-string path)
(uiop:write-string-file str path)

;; 路径处理
(uiop:merge-pathnames* subdirectory directory)
(uiop:native-namestring pathname)

;; 进程控制
(uiop:quit)  ; 退出程序
```

**在 mnyxt 中的使用示例**:
```lisp
;; browser.lisp
(defun quit (&optional (browser *browser*))
  ...
  (uiop:quit))

;; configuration.lisp
(defun ensure-directories ()
  (uiop:ensure-directories-exist (config-directory))
  (uiop:ensure-directories-exist (data-directory)))
```

**安装**:
```lisp
;; UIOP 随 ASDF 一起提供，无需单独安装
(ql:quickload :asdf)
```

---

### 8. ASDF (Another System Definition Facility)

**Quicklisp 名称**: `:asdf`

**官方仓库**: https://gitlab.common-lisp.net/asdf/asdf

**作用**: Common Lisp 构建系统

ASDF 是 Common Lisp 的标准系统定义和构建工具。

**mnyxt 中的使用**:
- 定义系统依赖和组件
- 编译和加载系统
- 源码注册

**核心 API**:
```lisp
;; 系统加载
(asdf:load-system :mnyxt)
(asdf:compile-system :mnyxt)

;; 源码注册
(asdf:initialize-source-registry
 '(:source-registry
   (:tree #p"D:/LISP/mnyxt/")
   :inherit-configuration))
```

**mnyxt.asd 结构解析**:
```lisp
(asdf:defsystem #:mnyxt
  :version "0.1.0"
  :author "Your Name"
  :license "BSD-3-Clause"
  :description "A minimal Nyxt-like browser"
  :depends-on (...)          ; 依赖列表
  :serial t                  ; 顺序编译
  :pathname "source/"        ; 源码路径
  :components (...))         ; 组件列表
```

---

## 依赖关系图

```
mnyxt
├── alexandria      (工具函数)
├── closer-mop      (MOP 支持)
├── bordeaux-threads (线程)
├── quri            (URI 处理)
├── str             (字符串处理)
├── local-time      (时间处理)
├── uiop            (系统接口)
└── asdf            (构建系统)
```

---

## 安装所有依赖

### 方式一：使用 install-deps.bat 脚本

```cmd
install-deps.bat
```

### 方式二：使用 Quicklisp 手动安装

```lisp
(ql:quickload '(:alexandria
                :closer-mop
                :bordeaux-threads
                :quri
                :str
                :local-time
                :uiop
                :asdf))
```

### 方式三：一键安装并编译

```cmd
sbcl --load quicklisp/setup.lisp ^
     --eval "(ql:quickload :mnyxt)" ^
     --load build.lisp ^
     --quit
```

---

## 版本兼容性

| 库 | 最低版本 | 推荐版本 |
|-----|----------|----------|
| Alexandria | 0.35 | 最新 |
| Closer MOP | 2.22 | 最新 |
| Bordeaux Threads | 0.8 | 最新 |
| Quri | 0.2.0 | 最新 |
| Str | 1.0 | 最新 |
| Local-Time | 2019-03 | 最新 |
| ASDF/UIOP | 3.3 | 最新 (随 SBCL 提供) |

---

## 可选依赖（开发用）

以下库在开发过程中可能有用，但不是运行所必需的：

| 库 | 用途 |
|-----|------|
| `:slime` | Emacs 集成开发环境 |
| `:slynx` | SLIME 后端 |
| `:fiveam` | 单元测试框架 |
| `:docutils` | 文档生成 |

---

## 故障排除

### 问题：依赖下载失败

**解决方案**：使用镜像源
```lisp
;; 在 ~/.quicklisp/config.lisp 中配置镜像
(ql-config:config-set :mirrors '("https://mirror.example.com/"))
```

### 问题：SBCL 包锁定错误

**解决方案**：更新依赖库到最新版本
```lisp
(ql:update-all-dists)
(ql:update-client)
```

### 问题：版本冲突

**解决方案**：清除 FASL 文件后重新编译
```cmd
del /Q source\*.fasl
build.bat
```

---

## 总结

mnyxt 的依赖库选择遵循以下原则：

1. **最小化依赖**：仅依赖必要且稳定的库
2. **社区标准**：优先选择社区广泛使用的库
3. **跨平台兼容**：所有依赖都支持 Windows、Linux、macOS
4. **活跃维护**：优先选择持续维护的库

这些依赖库为 mnyxt 提供了坚实的基础，使得核心代码可以专注于浏览器功能的实现，而不需要重复造轮子。
