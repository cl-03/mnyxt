;;;; command.lisp - Command system for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Command class
;;; ============================================================================

(define-class command ()
  ((name
    nil
    :type symbol
    :documentation "Name of the command.")
   (command-function
    nil
    :type function
    :documentation "The command function.")
   (arguments
    nil
    :type list
    :documentation "List of argument specifications.")
   (command-documentation
    nil
    :type (or string null)
    :documentation "Documentation string for the command.")
   (keybindings
    nil
    :type (list-of cons)
    :documentation "List of keybinding cons cells (keyscheme . keys)."))
  (:export-class-name-p t)
  (:export-accessor-names-p t)
  (:documentation "A command that can be executed by the user."))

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
  (let ((prompt (format nil "~a~@[ (~a)~]: "
                        name
                        (unless (string-empty-p doc) doc))))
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
