;;;; input.lisp - Input handling for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Input context class
;;; ============================================================================

(define-class input-context ()
  ((name
    nil
    :type symbol
    :documentation "Name of the input context.")
   (keybindings
    (make-hash-table :test #'equal)
    :type hash-table
    :documentation "Hash table of key sequences to commands.")
   (parent
    nil
    :type (or null input-context)
    :documentation "Parent input context for inheritance.")
   (enabled-p
    t
    :type boolean
    :documentation "Whether this input context is active."))
  (:export-class-name-p t)
  (:export-accessor-names-p t)
  (:documentation "An input context containing keybindings."))

(defmethod print-object ((context input-context) stream)
  "Print input context representation."
  (print-unreadable-object (context stream :type t)
    (format stream "~a (~a bindings)"
            (slot-value context 'name)
            (hash-table-count (slot-value context 'keybindings)))))

;;; ============================================================================
;;; Global input contexts
;;; ============================================================================

(defvar *input-contexts* (make-hash-table :test #'eq)
  "Registry of all input contexts.")

(defvar *current-input-context* nil
  "The currently active input context.")

(export-always '*current-input-context*)

;;; ============================================================================
;;; Input context management
;;; ============================================================================

(export-always 'make-input-context)
(defun make-input-context (name &key parent)
  "Create a new input context with NAME.
If PARENT is provided, inherit keybindings from it."
  (let ((context (make-instance 'input-context
                                :name name
                                :parent parent)))
    (setf (gethash name *input-contexts*) context)
    context))

(export-always 'find-input-context)
(defun find-input-context (name)
  "Find input context by NAME."
  (gethash name *input-contexts*))

(export-always 'delete-input-context)
(defun delete-input-context (name)
  "Delete input context with NAME."
  (remhash name *input-contexts*))

(export-always 'list-input-contexts)
(defun list-input-contexts ()
  "Return a list of all input contexts."
  (alexandria:hash-table-values *input-contexts*))

(export-always 'set-input-context)
(defun set-input-context (name)
  "Set the current input context to NAME.
NAME can be a symbol, string, or input-context instance."
  (let ((context (if (input-context-p name)
                     name
                     (find-input-context name))))
    (when context
      (setf *current-input-context* context)
      context)))

(export-always 'enable-input-context)
(defun enable-input-context (name)
  "Enable input context with NAME."
  (let ((context (find-input-context name)))
    (when context
      (setf (slot-value context 'enabled-p) t))))

(export-always 'disable-input-context)
(defun disable-input-context (name)
  "Disable input context with NAME."
  (let ((context (find-input-context name)))
    (when context
      (setf (slot-value context 'enabled-p) nil))))

;;; ============================================================================
;;; Keybinding management
;;; ============================================================================

(export-always 'define-key)
(defun define-key (context keys command)
  "Bind KEYS to COMMAND in CONTEXT.
CONTEXT can be a symbol, string, or input-context instance.
KEYS is a string representing the key sequence (e.g., \"C-g\", \"M-x\").
COMMAND can be a command name, function, or nil to unbind."
  (let ((context (if (input-context-p context)
                     context
                     (find-input-context context))))
    (when context
      (let ((keymap (slot-value context 'keybindings)))
        (if command
            (setf (gethash keys keymap) command)
            (remhash keys keymap))))))

(export-always 'unbind-key)
(defun unbind-key (context keys)
  "Unbind KEYS in CONTEXT."
  (define-key context keys nil))

(export-always 'lookup-key)
(defun lookup-key (context keys)
  "Look up the command bound to KEYS in CONTEXT.
Returns NIL if no binding is found."
  (let ((context (if (input-context-p context)
                     context
                     (find-input-context context))))
    (when context
      (gethash keys (slot-value context 'keybindings)))))

(export-always 'list-keybindings)
(defun list-keybindings (context)
  "Return a list of all keybindings in CONTEXT."
  (let ((context (if (input-context-p context)
                     context
                     (find-input-context context))))
    (when context
      (let ((bindings nil))
        (maphash (lambda (keys command)
                   (push (cons keys command) bindings))
                 (slot-value context 'keybindings))
        bindings))))

;;; ============================================================================
;;; Key scheme
;;; ============================================================================

(define-class key-scheme ()
  ((name
    nil
    :type symbol
    :documentation "Name of the key scheme.")
   (description
    nil
    :type (or string null)
    :documentation "Description of the key scheme.")
   (prefix
    nil
    :type (or string null)
    :documentation "Key prefix for this scheme (e.g., \"C-x\").")
   (bindings
    (make-hash-table :test #'equal)
    :type hash-table
    :documentation "Hash table of key sequences to commands."))
  (:export-class-name-p t)
  (:export-accessor-names-p t)
  (:documentation "A key scheme containing keybindings."))

(defvar *key-schemes* (make-hash-table :test #'eq)
  "Registry of all key schemes.")

(export-always 'define-key-scheme)
(defun define-key-scheme (name &key description prefix)
  "Define a new key scheme with NAME.
DESCRIPTION is an optional description.
PREFIX is an optional key prefix."
  (let ((scheme (make-instance 'key-scheme
                               :name name
                               :description description
                               :prefix prefix)))
    (setf (gethash name *key-schemes*) scheme)
    scheme))

(export-always 'find-key-scheme)
(defun find-key-scheme (name)
  "Find key scheme by NAME."
  (gethash name *key-schemes*))

(export-always 'bind-key-scheme)
(defun bind-key-scheme (scheme keys command)
  "Bind KEYS to COMMAND in key SCHEME."
  (let ((scheme (if (key-scheme-p scheme)
                    scheme
                    (find-key-scheme scheme))))
    (when scheme
      (setf (gethash keys (slot-value scheme 'bindings)) command))))

(export-always 'lookup-key-scheme)
(defun lookup-key-scheme (scheme keys)
  "Look up the command bound to KEYS in SCHEME."
  (let ((scheme (if (key-scheme-p scheme)
                    scheme
                    (find-key-scheme scheme))))
    (when scheme
      (gethash keys (slot-value scheme 'bindings)))))

;;; ============================================================================
;;; Key parsing
;;; ============================================================================

(export-always 'parse-key-string)
(defun parse-key-string (key-string)
  "Parse KEY-STRING into a normalized form.

Recognized modifiers:
- C- or Control- : Control key
- M- or Meta- or Alt- : Meta/Alt key
- S- or Shift- : Shift key
- s- or Super- : Super key

Examples:
- \"C-g\" -> Control+G
- \"M-x\" -> Meta+X
- \"C-x C-f\" -> Control+X followed by Control+F
- \"RET\" -> Return key
- \"SPC\" -> Space key"
  (let ((parts (str:split " " key-string :omit-nulls t)))
    (mapcar (lambda (part)
              (let ((modifiers nil)
                    (key part))
                ;; Parse modifiers
                (loop
                  (cond
                    ((str:starts-with-p "C-" key)
                     (push :control modifiers)
                     (setf key (subseq key 2)))
                    ((str:starts-with-p "Control-" key)
                     (push :control modifiers)
                     (setf key (subseq key 8)))
                    ((str:starts-with-p "M-" key)
                     (push :meta modifiers)
                     (setf key (subseq key 2)))
                    ((str:starts-with-p "Meta-" key)
                     (push :meta modifiers)
                     (setf key (subseq key 5)))
                    ((str:starts-with-p "Alt-" key)
                     (push :meta modifiers)
                     (setf key (subseq key 4)))
                    ((str:starts-with-p "S-" key)
                     (push :shift modifiers)
                     (setf key (subseq key 2)))
                    ((str:starts-with-p "Shift-" key)
                     (push :shift modifiers)
                     (setf key (subseq key 6)))
                    ((str:starts-with-p "s-" key)
                     (push :super modifiers)
                     (setf key (subseq key 2)))
                    ((str:starts-with-p "Super-" key)
                     (push :super modifiers)
                     (setf key (subseq key 6)))
                    (t (return))))
                ;; Normalize special keys
                (setf key (normalize-key-name key))
                ;; Return normalized key spec
                (cons key modifiers)))
            parts)))

(defun normalize-key-name (key)
  "Normalize special key names."
  (let ((upper (string-upcase key)))
    (cond
      ((string= upper "Return") :ret)
      ((string= upper "Enter") :ret)
      ((string= upper "Space") :space)
      ((string= upper "Tab") :tab)
      ((string= upper "Escape") :esc)
      ((string= upper "Backspace") :backspace)
      ((string= upper "Delete") :delete)
      ((string= upper "Home") :home)
      ((string= upper "End") :end)
      ((string= upper "PageUp") :pageup)
      ((string= upper "Page-Down") :pagedown)
      ((string= upper "Up") :up)
      ((string= upper "Down") :down)
      ((string= upper "Left") :left)
      ((string= upper "Right") :right)
      ((string= upper "Insert") :insert)
      (t
       (if (= (length key) 1)
           (char-upcase (char key 0))
           (string-downcase key))))))

;;; ============================================================================
;;; Key event handling
;;; ============================================================================

(defvar *key-queue* nil
  "Queue of pending key events for multi-key sequences.")

(defvar *key-queue-timeout* 1.0
  "Timeout in seconds for multi-key sequences.")

(defvar *key-queue-timer* nil
  "Timer for key queue timeout.")

(export-always 'handle-key-event)
(defun handle-key-event (key-event &optional (context *current-input-context*))
  "Handle a key event.
KEY-EVENT is a list of (key . modifiers) or a key string.
Returns T if the key was handled, NIL otherwise."
  ;; Add key to queue
  (push key-event *key-queue*)

  ;; Cancel existing timer
  (when *key-queue-timer*
    (ignore-errors (bordeaux-threads:destroy-thread *key-queue-timer*)))

  ;; Set up timeout to clear queue
  (setf *key-queue-timer*
        (run-thread
         (lambda ()
           (sleep *key-queue-timeout*)
           (setf *key-queue* nil))))

  ;; Try to find matching binding
  (let* ((key-seq (format nil "~{~a~^ ~}" (reverse *key-queue*)))
         (command (handle-key-sequence key-seq context)))
    (when command
      ;; Clear queue on successful match
      (setf *key-queue* nil)
      ;; Execute command
      (execute-command command)
      t)))

(export-always 'handle-key-sequence)
(defun handle-key-sequence (keys &optional (context *current-input-context*))
  "Handle a complete key sequence.
KEYS is a string like \"C-x C-f\".
Returns the command if found, NIL otherwise."
  (let ((context (if (input-context-p context)
                     context
                     (find-input-context context))))
    (when context
      ;; First try exact match
      (let ((cmd (lookup-key context keys)))
        (if cmd
            cmd
            ;; Try with inheritance from parent
            (let ((parent (slot-value context 'parent)))
              (if parent
                  (lookup-key (find-input-context parent) keys)
                  nil)))))))

(export-always 'handle-keyscheme-key-event)
(defun handle-keyscheme-key-event (key-event &optional (keyscheme *current-keyscheme*))
  "Handle a key event using keyscheme.
KEY-EVENT is a key string like \"C-g\".
Returns T if the key was handled, NIL otherwise."
  (let ((keyscheme (if (keyscheme-p keyscheme)
                       keyscheme
                       (find-keyscheme keyscheme))))
    (when keyscheme
      (let ((command (lookup-key keyscheme key-event)))
        (when command
          (execute-command command)
          t)))))

(export-always 'handle-global-key)
(defun handle-global-key (key-event)
  "Handle a global key event that works in all contexts.
These keys are always active regardless of current mode."
  (let ((global-context (find-input-context 'global)))
    (when global-context
      (let ((command (lookup-key global-context key-event)))
        (when command
          (execute-command command)
          t)))))

(export-always 'read-key-sequence)
(defun read-key-sequence (&optional (timeout *key-queue-timeout*))
  "Read a key sequence from standard input with timeout.
Returns the key sequence as a string, or NIL on timeout."
  (let ((keys nil)
        (start-time (get-universal-time)))
    (loop
      (when (and timeout
                 (> (- (get-universal-time) start-time) timeout))
        (return nil))
      (when (listen *standard-input*)
        (let ((char (read-char *standard-input*)))
          (push char keys)
          ;; Check for complete sequence
          (when (or (char= char #\Newline)
                    (char= char #\Return))
            (return (coerce (nreverse keys) 'string)))))
      (sleep 0.01))))

(export-always 'prompt-for-keys)
(defun prompt-for-keys (prompt-string)
  "Prompt user for a key sequence."
  (format t "~a: " prompt-string)
  (finish-output)
  (let ((key-seq (read-key-sequence)))
    (when key-seq
      (format t "~a~%" key-seq)
      key-seq)))

;;; ============================================================================
;;; Default input contexts
;;; ============================================================================

(defun initialize-default-input-contexts ()
  "Initialize default input contexts."
  ;; Global context (always active)
  (make-input-context 'global)
  ;; Normal context (default for browsing)
  (make-input-context 'normal :parent 'global)
  ;; Insert context (for text input)
  (make-input-context 'insert :parent 'global)
  ;; Prompt context (for prompt buffers)
  (make-input-context 'prompt :parent 'global)
  ;; Help context (for help buffers)
  (make-input-context 'help :parent 'global))

;; Initialize on load
(initialize-default-input-contexts)
