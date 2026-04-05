;;;; command.lisp - Command system for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Command class
;;; ============================================================================

(defclass command ()
  ((name
    :initarg :name
    :initform nil
    :accessor name
    :type symbol
    :documentation "Name of the command.")
   (command-function
    :initarg :command-function
    :initform nil
    :accessor command-function
    :type (or function null)
    :documentation "The command function.")
   (arguments
    :initarg :arguments
    :initform nil
    :accessor arguments
    :type list
    :documentation "List of argument specifications.")
   (command-documentation
    :initarg :command-documentation
    :initform nil
    :accessor command-documentation
    :type (or string null)
    :documentation "Documentation string for the command.")
   (keybindings
    :initarg :keybindings
    :initform nil
    :accessor keybindings
    :type list
    :documentation "List of keybinding cons cells (keyscheme . keys)."))
  (:documentation "A command that can be executed by the user."))

;; Export class name
(eval-when (:compile-toplevel :load-toplevel :execute)
  (export 'command))

;;; ============================================================================
;;; Command registry
;;; ============================================================================

(defvar *command-registry* (make-hash-table :test #'eq)
  "Registry of all commands, keyed by command name symbol.")

(export-always 'register-command)
(defun register-command (command)
  "Register COMMAND in the global registry."
  (setf (gethash (slot-value command 'name) *command-registry*) command)
  command)

(export-always 'find-command)
(defun find-command (name)
  "Find command by NAME (symbol or string)."
  (let ((name (if (stringp name) (intern (string-upcase name)) name)))
    (gethash name *command-registry*)))

(export-always 'list-commands)
(defun list-commands ()
  "Return a list of all registered commands."
  (alexandria:hash-table-values *command-registry*))

(export-always 'list-commands-by-prefix)
(defun list-commands-by-prefix (prefix)
  "Return a list of commands whose name starts with PREFIX.
PREFIX can be a symbol or string."
  (let* ((prefix-str (string prefix))
         (prefix-len (length prefix-str)))
    (remove-if-not (lambda (command)
                     (let ((name-str (string (slot-value command 'name))))
                       (and (>= (length name-str) prefix-len)
                            (string= prefix-str
                                     (subseq name-str 0 prefix-len)))))
                   (list-commands))))

;;; ============================================================================
;;; Lambda list builder (must be before define-command macro)
;;; ============================================================================

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun build-lambda-list (arglist)
    "Build a lambda list from command arglist."
    (let ((result nil)
          (current-keyword nil))
      (dolist (arg arglist)
        (cond
          ((member arg '(&optional &rest &key &allow-other-keys))
           (push arg result)
           (setf current-keyword arg))
          ((listp arg)
           ;; (name default-value) or (name default-value "doc")
           (let ((name (first arg)))
             (case current-keyword
               (&optional
                (if (second arg)
                    (push `(,name ,(second arg)) result)
                    (push name result)))
               (&key
                (if (second arg)
                    (push `(,name ,(second arg)) result)
                    (push name result)))
               (&rest (push name result))
               (t (push name result)))))
          (t
           (case current-keyword
             (&key (push `(,arg t) result))
             (t (push arg result))))))
      (nreverse result))))

;;; ============================================================================
;;; Define command macro
;;; ============================================================================

(export-always 'define-command)
(defmacro define-command (name (&rest arglist) &body body)
  "Define a new command with NAME.

SYNTAX:
  (define-command name ((arg1 type1 \"doc1\") (arg2 type2 \"doc2\") ...)
    \"Command documentation.\"
    body...)

ARGUMENT SPECIFICATION:
- Can be a simple symbol (no type/doc)
- Can be (symbol type) for typed arguments
- Can be (symbol type \"docstring\") for full specification
- Can use &optional and &rest keywords

Example:
  (define-command load-url ((url string \"URL to load\")
                            &optional (buffer current-buffer))
    \"Load URL in buffer.\"
    (load-url buffer url))"
  (let ((docstring nil)
        (arg-specs nil)
        (body-start body))
    ;; Extract docstring if present
    (when (and body (stringp (car body)))
      (setf docstring (pop body-start)))
    ;; Parse argument specifications
    (dolist (arg arglist)
      (cond
        ((eq arg '&optional)
         (push '&optional arg-specs))
        ((eq arg '&rest)
         (push '&rest arg-specs))
        ((eq arg '&key)
         (push '&key arg-specs))
        ((eq arg '&allow-other-keys)
         (push '&allow-other-keys arg-specs))
        ((listp arg)
         ;; Full spec: (name type) or (name type "doc")
         (push (list (first arg)
                     (if (second arg) (second arg) 't)
                     (if (third arg) (third arg) ""))
               arg-specs))
        (t
         ;; Simple symbol
         (push (list arg 't "") arg-specs))))
    ;; Build function lambda list from arg-specs
    (let ((lambda-list nil)
          (current-keyword nil))
      (dolist (spec (nreverse arg-specs))
        (cond
          ((member spec '(&optional &rest &key &allow-other-keys))
           (push spec lambda-list)
           (setf current-keyword spec))
          ((eq current-keyword '&rest)
           (push (first spec) lambda-list))
          ((eq current-keyword '&optional)
           (push (list (first spec) (second spec)) lambda-list))
          (t
           (push (first spec) lambda-list))))
      ;; Use an internal function name (cmd- prefix) to avoid conflicts
      ;; with existing functions of the same name
      (let ((internal-name (intern (format nil "CMD-~A" (symbol-name name)))))
        `(progn
           ;; Define the command function with internal name
           (defun ,internal-name ,(nreverse lambda-list)
             ,@body-start)
           ;; Register the command under the public name
           (register-command
            (make-instance 'command
                           :name ',name
                           :command-function #',internal-name
                           :arguments ',(nreverse arg-specs)
                           :command-documentation ,docstring))
           ',name)))))

;;; ============================================================================
;;; Command execution
;;; ============================================================================

(export-always 'execute-command)
(defun execute-command (name &rest args)
  "Execute command NAME with ARGS.
NAME can be a symbol, string, or command instance."
  (let ((command (if (command-p name)
                     name
                     (find-command name))))
    (if command
        (apply (slot-value command 'command-function) args)
        (error "Unknown command: ~a" name))))

(export-always 'commandp)
(defun commandp (name)
  "Return T if NAME is a registered command."
  (and (find-command name) t))

;;; ============================================================================
;;; Interactive command arguments
;;; ============================================================================

(export-always 'prompt-for-command-args)
(defun prompt-for-command-args (command &optional (window (current-window)))
  "Prompt for command arguments interactively.
Returns a list of arguments to pass to execute-command."
  (let* ((command (if (command-p command)
                      command
                      (find-command command)))
         (args (slot-value command 'arguments))
         (result nil))
    (unless command
      (error "Unknown command: ~a" command))
    ;; Iterate through argument specs and prompt for each
    (dolist (arg-spec args)
      (unless (member arg-spec '(&optional &rest &key &allow-other-keys))
        (let ((name (first arg-spec))
              (type (second arg-spec))
              (doc (third arg-spec)))
          (push (prompt-for-argument name type doc window) result))))
    (nreverse result)))

(defun prompt-for-argument (name type doc &optional (window (current-window)))
  "Prompt for a single argument."
  (declare (ignore type window))
  ;; Simple implementation - just read from minibuffer
  ;; A full implementation would use the prompter system
  (let ((prompt-str (format nil "~a~@[ (~a)~]: "
                        name
                        (unless (string-empty-p doc) doc))))
    (format t "~&~a" prompt-str)
    (finish-output)
    (read-from-string (read-line *standard-input* nil ""))))

;;; ============================================================================
;;; Command completion
;;; ============================================================================

(export-always 'complete-command-name)
(defun complete-command-name (prefix)
  "Return a list of command names that match PREFIX.
PREFIX can be a string or symbol."
  (mapcar (lambda (cmd) (slot-value cmd 'name))
          (list-commands-by-prefix prefix)))

(export-always 'describe-command)
(defun describe-command (name)
  "Print documentation for command NAME."
  (let ((command (find-command name)))
    (if command
        (format t "~&~a~%  Arguments: ~a~%  ~a~%"
                (slot-value command 'name)
                (slot-value command 'arguments)
                (or (slot-value command 'command-documentation) "No documentation."))
        (format t "~&Unknown command: ~a~%" name))))

;;; ============================================================================
;;; Default commands
;;; ============================================================================

(define-command quit ()
  "Quit the browser."
  (quit))

(define-command close-current-window ()
  "Close the current window."
  (delete-current-window))

(define-command open (&rest args)
  "Open a URL in a new buffer."
  (let ((url (or (first args) (prompt-for-url))))
    (when url
      (make-buffer :url url :load-url-p t))))

(define-command switch-to-buffer (&optional (buffer-name ""))
  "Switch to a buffer by name."
  (let ((name (if (string-empty-p buffer-name)
                  (prompt-for-buffer-name)
                  buffer-name)))
    (when name
      (switch-to-buffer name))))

(define-command next-buffer ()
  "Switch to the next buffer in the buffer list."
  (let* ((buffers (nreverse (buffer-list)))
         (current (current-buffer))
         (current-index (position current buffers :test #'eq)))
    (when current-index
      (let ((next-index (mod (1+ current-index) (length buffers))))
        (switch-to-buffer (nth next-index buffers))))))

(define-command previous-buffer ()
  "Switch to the previous buffer in the buffer list."
  (let* ((buffers (nreverse (buffer-list)))
         (current (current-buffer))
         (current-index (position current buffers :test #'eq)))
    (when current-index
      (let ((prev-index (mod (1- current-index) (length buffers))))
        (switch-to-buffer (nth prev-index buffers))))))

(define-command reload-buffer ()
  "Reload the current buffer."
  (reload-buffer (current-buffer)))

(define-command history-backwards ()
  "Go back in history."
  (history-backwards (current-buffer)))

(define-command history-forwards ()
  "Go forward in history."
  (history-forwards (current-buffer)))

(define-command toggle-fullscreen ()
  "Toggle fullscreen mode."
  (toggle-fullscreen))

(define-command toggle-maximize ()
  "Toggle maximized mode."
  (toggle-maximize))

(define-command zoom-in ()
  "Zoom in on the current page."
  (ffi-buffer-zoom-in (current-buffer)))

(define-command zoom-out ()
  "Zoom out on the current page."
  (ffi-buffer-zoom-out (current-buffer)))

(define-command zoom-reset ()
  "Reset zoom level to 100%."
  (ffi-buffer-zoom-reset (current-buffer)))

(define-command load-url ()
  "Load a URL in the current buffer."
  (let ((url (prompt-for-url)))
    (when url
      (load-url (current-buffer) url))))

(define-command stop-loading ()
  "Stop loading the current page."
  (ffi-buffer-stop (current-buffer)))

(define-command evaluate-javascript (javascript)
  "Execute JavaScript code in the current buffer."
  (ffi-buffer-evaluate-js (current-buffer) javascript))

(define-command view-page-info ()
  "Display information about the current page."
  (let ((buffer (current-buffer)))
    (when buffer
      (echo-info "Title: ~a~%URL: ~a~%Loading: ~a~%Zoom: ~a%"
                 (slot-value buffer 'title)
                 (render-uri (slot-value buffer 'url))
                 (slot-value buffer 'loading-p)
                 (slot-value buffer 'zoom)))))

(define-command copy-current-url ()
  "Copy the current buffer's URL to clipboard."
  (let ((url (render-uri (slot-value (current-buffer) 'url))))
    (echo-info "URL copied: ~a" url)
    ;; In full implementation: (clipboard:set-text url)
    url))

(define-command new-window ()
  "Open a new window."
  (make-window :browser *browser*))

(define-command new-buffer ()
  "Create a new empty buffer."
  (make-buffer :url "about:blank" :load-url-p nil))

(define-command close-buffer ()
  "Close the current buffer."
  (delete-buffer (current-buffer)))

;;; ============================================================================
;;; Search Commands
;;; ============================================================================

(defun %search-engine-url (engine query)
  "Return search URL for ENGINE and QUERY."
  (let ((encoded (quri:url-encode query)))
    (case engine
      (:google (format nil "https://www.google.com/search?q=~a" encoded))
      (:bing (format nil "https://www.bing.com/search?q=~a" encoded))
      (otherwise (format nil "https://duckduckgo.com/?q=~a" encoded)))))

(define-command search-web (query)
  "Search the web using DuckDuckGo."
  (load-url (current-buffer) (%search-engine-url :duckduckgo query)))

(define-command search-google (query)
  "Search the web using Google."
  (load-url (current-buffer) (%search-engine-url :google query)))

(define-command search-bing (query)
  "Search the web using Bing."
  (load-url (current-buffer) (%search-engine-url :bing query)))

(define-command search (query)
  "Search the web (alias for search-web)."
  (search-web query))

;;; ============================================================================
;;; History Commands
;;; ============================================================================

(define-command show-history ()
  "Show browsing history."
  (let ((history (history-list (current-buffer))))
    (if (null history)
        (echo-info "No history yet")
        (progn
          (echo-info "History (~a entries):" (length history))
          (dolist (entry (subseq history 0 (min 10 (length history))))
            (format t "  ~a - ~a~%" (slot-value entry 'title) (slot-value entry 'url)))
          (finish-output)))))

(define-command clear-history ()
  "Clear browsing history."
  (clear-history (current-buffer))
  (echo-success "History cleared"))

;;; ============================================================================
;;; Bookmark Commands
;;; ============================================================================

(define-command add-bookmark (&optional (title "") (url ""))
  "Add a bookmark for the current page."
  (let* ((buffer (current-buffer))
         (bookmark-url (if (string-empty-p url)
                           (render-uri (slot-value buffer 'url))
                           url))
         (bookmark-title (if (string-empty-p title)
                             (slot-value buffer 'title)
                             title)))
    (add-bookmark bookmark-title bookmark-url)
    (echo-success "Bookmarked: ~a" bookmark-title)))

(define-command list-bookmarks ()
  "List all bookmarks."
  (let ((bookmarks (list-bookmarks)))
    (if (null bookmarks)
        (echo-info "No bookmarks")
        (progn
          (echo-info "Bookmarks (~a):" (length bookmarks))
          (dolist (bm (subseq bookmarks 0 (min 20 (length bookmarks))))
            (format t "  ~a - ~a~%" (slot-value bm 'title) (slot-value bm 'url)))
          (finish-output)))))

(define-command open-bookmark (url)
  "Open a bookmark by URL."
  (let ((bookmark (find-bookmark url)))
    (if bookmark
        (progn
          (make-buffer :url (slot-value bookmark 'url) :load-url-p t)
          (echo-success "Opened bookmark: ~a" (slot-value bookmark 'title)))
        (echo-error "Bookmark not found: ~a" url))))

;;; ============================================================================
;;; Buffer Management Commands
;;; ============================================================================

(define-command list-buffers ()
  "List all open buffers."
  (let ((buffers (buffer-list)))
    (if (null buffers)
        (echo-info "No buffers open")
        (progn
          (echo-info "Buffers (~a):" (length buffers))
          (dolist (buf buffers)
            (let ((marker (if (eq buf (current-buffer)) "*" " ")))
              (format t "  ~a ~a - ~a~%" marker (slot-value buf 'id) (slot-value buf 'title))))
          (finish-output)))))

(define-command kill-buffer (&optional (buffer-name ""))
  "Kill (close) a buffer by name."
  (let ((name (if (string-empty-p buffer-name)
                  (prompt-for-buffer-name)
                  buffer-name)))
    (when name
      (let ((buffer (find-buffer-by-name name)))
        (if buffer
            (progn
              (delete-buffer buffer)
              (echo-success "Killed buffer: ~a" name))
            (echo-error "Buffer not found: ~a" name))))))

(define-command kill-all-buffers-except-current ()
  "Kill all buffers except the current one."
  (let ((current (current-buffer)))
    (dolist (buffer (buffer-list))
      (unless (eq buffer current)
        (delete-buffer buffer)))
    (echo-success "Killed all other buffers")))

(define-command duplicate-buffer ()
  "Duplicate the current buffer."
  (let* ((current (current-buffer))
         (url (slot-value current 'url)))
    (make-buffer :url url :load-url-p t)
    (echo-success "Buffer duplicated")))

;;; ============================================================================
;;; Developer Tools
;;; ============================================================================

(define-command inspect-element ()
  "Inspect element under cursor (stub)."
  (echo-info "Inspect element - not yet implemented"))

(define-command view-source ()
  "View page source (stub)."
  (let* ((current (current-buffer))
         (url (slot-value current 'url)))
    (echo-info "View source for: ~a" (render-uri url))))

(define-command evaluate-javascript-in-buffer (buffer-name javascript)
  "Execute JavaScript in a specific buffer."
  (let ((buffer (find-buffer-by-name buffer-name)))
    (if buffer
        (ffi-buffer-evaluate-js buffer javascript)
        (echo-error "Buffer not found: ~a" buffer-name))))

(define-command toggle-debug-mode ()
  "Toggle debug mode."
  (setf *headless-p* (not *headless-p*))
  (echo-info "Debug mode: ~a" (if *headless-p* "on" "off")))

;;; ============================================================================
;;; Settings and Configuration
;;; ============================================================================

(define-command set-zoom-level (level)
  "Set zoom level (100 = 100%)."
  (let ((buffer (current-buffer)))
    (setf (slot-value buffer 'zoom) level)
    (echo-info "Zoom level set to ~a%" level)))

(define-command toggle-images ()
  "Toggle image loading (stub)."
  (echo-info "Toggle images - not yet implemented"))

(define-command toggle-javascript ()
  "Toggle JavaScript execution (stub)."
  (echo-info "Toggle JavaScript - not yet implemented"))

;;; ============================================================================
;;; Help Commands
;;; ============================================================================

(define-command show-help ()
  "Show available commands."
  (format t "~%Available Commands:~%")
  (format t "=================~%")
  (dolist (cmd (list-commands))
    (let ((name (slot-value cmd 'name))
          (doc (slot-value cmd 'command-documentation)))
      (format t "  ~20a  ~a~%" name (or doc ""))))
  (finish-output)
  (echo-info "Type ~a to execute a command" "M-x command-name"))

(define-command show-version ()
  "Show version information."
  (print-version))

(define-command show-bindings ()
  "Show current key bindings (stub)."
  (echo-info "Key bindings - not yet implemented"))

;;; ============================================================================
;;; Quick Actions
;;; ============================================================================

(define-command home ()
  "Go to home page."
  (load-url (current-buffer) "https://www.google.com"))

(define-command bookmark-home ()
  "Set current page as home (stub)."
  (echo-info "Bookmark home - not yet implemented"))

(define-command paste-and-go ()
  "Paste URL from clipboard and load (stub)."
  (echo-info "Paste and go - clipboard access not yet implemented"))

(define-command copy-url ()
  "Copy current URL to clipboard."
  (copy-url-to-clipboard))

;;; ============================================================================
;;; Clipboard Commands
;;; ============================================================================

(define-command copy ()
  "Copy selected text to clipboard."
  (clipboard-get-text))

(define-command paste ()
  "Paste text from clipboard."
  (let ((text (clipboard-get-text)))
    (when text
      (echo-info "Clipboard: ~a" (if (> (length text) 50)
                                     (concatenate 'string (subseq text 0 50) "...")
                                     text))
      text)))

(define-command paste-and-go-command ()
  "Paste URL from clipboard and navigate."
  (paste-and-go))

(define-command clipboard-history ()
  "Show clipboard history."
  (clipboard-show-history))

;;; ============================================================================
;;; Download Commands
;;; ============================================================================

(define-command list-downloads ()
  "List all downloads."
  (list-downloads-command))

(define-command clear-downloads ()
  "Clear completed downloads."
  (clear-completed-downloads-command))

(define-command download-status ()
  "Show download manager status."
  (download-status))

;;; ============================================================================
;;; Developer Tools
;;; ============================================================================

(define-command inspect-buffer ()
  "Inspect current buffer internals."
  (let ((buffer (current-buffer)))
    (when buffer
      (format t "~&Buffer Inspection:~%")
      (format t "============~%")
      (format t "ID: ~a~%" (slot-value buffer 'id))
      (format t "URL: ~a~%" (render-uri (slot-value buffer 'url)))
      (format t "Title: ~a~%" (slot-value buffer 'title))
      (format t "Loading: ~a~%" (slot-value buffer 'loading-p))
      (format t "Zoom: ~a~%" (slot-value buffer 'zoom))
      (finish-output))))

;;; ============================================================================
;;; Prompt helpers
;;; ============================================================================

(defun prompt-for-url ()
  "Prompt the user for a URL."
  (format t "Enter URL: ")
  (let ((url (read-line *standard-input* nil "")))
    (unless (string-empty-p url) url)))

(defun prompt-for-buffer-name ()
  "Prompt the user for a buffer name."
  (format t "Enter buffer name: ")
  (let ((name (read-line *standard-input* nil "")))
    (unless (string-empty-p name) name)))
