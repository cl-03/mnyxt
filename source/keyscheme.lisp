;;;; keyscheme.lisp - Key scheme management for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Keyscheme class
;;; ============================================================================

(define-class keyscheme ()
  ((name
    nil
    :type symbol
    :documentation "Name of the keyscheme.")
   (keyscheme-documentation
    nil
    :type (or string null)
    :documentation "Documentation string for the keyscheme.")
   (bindings
    (make-hash-table :test #'equal)
    :type hash-table
    :documentation "Hash table mapping key sequences to commands."))
  (:export-class-name-p t)
  (:export-accessor-names-p t)
  (:documentation "A keyscheme containing key bindings."))

(defmethod print-object ((keyscheme keyscheme) stream)
  "Print keyscheme representation."
  (print-unreadable-object (keyscheme stream :type t)
    (format stream "~a (~a bindings)"
            (slot-value keyscheme 'name)
            (hash-table-count (slot-value keyscheme 'bindings)))))

;;; ============================================================================
;;; Keyscheme registry
;;; ============================================================================

(defvar *keyschemes* (make-hash-table :test #'eq)
  "Registry of all keyschemes.")

(defvar *current-keyscheme* nil
  "The currently active keyscheme.")

(export-always '*current-keyscheme*)

;;; ============================================================================
;;; Define keyscheme macro
;;; ============================================================================

(export-always 'define-keyscheme)
(defmacro define-keyscheme (name &rest bindings)
  "Define a new keyscheme with NAME and key bindings.

SYNTAX:
  (define-keyscheme name
    \"Documentation string.\"
    ((\"key-sequence\" 'command)
     (\"key-sequence\" 'command)
     ...))

Example:
  (define-keyscheme normal-keyscheme
    \"Normal browsing keyscheme.\"
    ((\"C-g\" 'abort)
     (\"M-x\" 'execute-command)
     (\"C-t\" 'open-url)
     (\"C-w\" 'close-current-window)
     (\"M-n\" 'next-buffer)
     (\"M-p\" 'previous-buffer)
     (\"C-r\" 'history-backwards)
     (\"C-f\" 'history-forwards)))"
  (let ((docstring nil)
        (binding-list nil))
    ;; Check for docstring
    (when (and bindings (stringp (car bindings)))
      (setf docstring (pop bindings)))
    ;; Parse bindings
    (dolist (binding bindings)
      (when (and (listp binding) (>= (length binding) 2))
        (push binding binding-list)))
    `(progn
       (defparameter ,name
         (let ((keyscheme (make-instance 'keyscheme
                                         :name ',name
                                         :keyscheme-documentation ,docstring)))
           ,@(mapcar (lambda (b)
                       `(setf (gethash ,(first b)
                                       (slot-value keyscheme 'bindings))
                              ,(second b)))
                     (nreverse binding-list))
           keyscheme))
       (setf (gethash ',name *keyschemes*) ,name)
       ',name)))

;;; ============================================================================
;;; Keyscheme accessors
;;; ============================================================================

(export-always 'make-keyscheme)
(defun make-keyscheme (name &key keyscheme-documentation)
  "Create a new keyscheme with NAME."
  (let ((keyscheme (make-instance 'keyscheme
                                  :name name
                                  :keyscheme-documentation keyscheme-documentation)))
    (setf (gethash name *keyschemes*) keyscheme)
    keyscheme))

(export-always 'find-keyscheme)
(defun find-keyscheme (name)
  "Find keyscheme by NAME."
  (gethash name *keyschemes*))

(export-always 'list-keyschemes)
(defun list-keyschemes ()
  "Return a list of all registered keyschemes."
  (alexandria:hash-table-values *keyschemes*))

(export-always 'set-current-keyscheme)
(defun set-current-keyscheme (name)
  "Set the current keyscheme to NAME.
NAME can be a symbol or keyscheme instance."
  (let ((keyscheme (if (keyscheme-p name)
                       name
                       (find-keyscheme name))))
    (when keyscheme
      (setf *current-keyscheme* keyscheme))))

;;; ============================================================================
;;; Key binding management
;;; ============================================================================

(export-always 'bind-key)
(defun bind-key (keyscheme keys command)
  "Bind KEYS to COMMAND in KEYSCHEME.
KEYSCHEME can be a symbol or keyscheme instance.
KEYS is a string (e.g., \"C-g\").
COMMAND can be a symbol, function, or nil to unbind."
  (let ((keyscheme (if (keyscheme-p keyscheme)
                       keyscheme
                       (find-keyscheme keyscheme))))
    (when keyscheme
      (let ((bindings (slot-value keyscheme 'bindings)))
        (if command
            (setf (gethash keys bindings) command)
            (remhash keys bindings))))))

(export-always 'unbind-key)
(defun unbind-key (keyscheme keys)
  "Unbind KEYS in KEYSCHEME."
  (bind-key keyscheme keys nil))

(export-always 'lookup-key)
(defun lookup-key (keyscheme keys)
  "Look up the command bound to KEYS in KEYSCHEME.
Returns NIL if no binding is found."
  (let ((keyscheme (if (keyscheme-p keyscheme)
                       keyscheme
                       (find-keyscheme keyscheme))))
    (when keyscheme
      (gethash keys (slot-value keyscheme 'bindings)))))

(export-always 'list-bindings)
(defun list-bindings (keyscheme)
  "Return a list of all key bindings in KEYSCHEME."
  (let ((keyscheme (if (keyscheme-p keyscheme)
                       keyscheme
                       (find-keyscheme keyscheme))))
    (when keyscheme
      (let ((bindings nil))
        (maphash (lambda (keys command)
                   (push (cons keys command) bindings))
                 (slot-value keyscheme 'bindings))
        bindings))))

(export-always 'describe-keyscheme)
(defun describe-keyscheme (name)
  "Print documentation for keyscheme NAME."
  (let ((keyscheme (find-keyscheme name)))
    (if keyscheme
        (progn
          (format t "~&~a~%" (slot-value keyscheme 'name))
          (when (slot-value keyscheme 'keyscheme-documentation)
            (format t "  ~a~%" (slot-value keyscheme 'keyscheme-documentation)))
          (format t "  Bindings:~%")
          (maphash (lambda (keys command)
                     (format t "    ~a => ~a~%" keys command))
                   (slot-value keyscheme 'bindings)))
        (format t "~&Unknown keyscheme: ~a~%" name))))

;;; ============================================================================
;;; Keyscheme inheritance
;;; ============================================================================

(define-class keyscheme-with-parent ()
  ((parent
    nil
    :type (or null keyscheme)
    :documentation "Parent keyscheme for inheritance."))
  (:export-class-name-p t)
  (:export-accessor-names-p t)
  (:documentation "A keyscheme that inherits bindings from a parent."))

(export-always 'lookup-key-with-inheritance)
(defun lookup-key-with-inheritance (keyscheme keys)
  "Look up KEYS in KEYSCHEME, checking parent if not found.
Returns the command if found, NIL otherwise."
  (let ((cmd (lookup-key keyscheme keys)))
    (if cmd
        cmd
        (let ((parent (slot-value keyscheme 'parent)))
          (if parent
              (lookup-key-with-inheritance parent keys)
              nil)))))

;;; ============================================================================
;;; Default keyschemes
;;; ============================================================================

(define-keyscheme normal-keyscheme
  "Normal browsing keyscheme."
  ("C-g" 'abort)
  ("M-x" 'execute-command)
  ("C-t" 'open)
  ("C-w" 'delete-current-window)
  ("M-n" 'next-buffer)
  ("M-p" 'previous-buffer)
  ("C-r" 'history-backwards)
  ("C-f" 'history-forwards)
  ("C-S-r" 'reload-buffer)
  ("M-FULLSCREEN" 'toggle-fullscreen)
  ("M-0" 'ffi-buffer-zoom-reset)
  ("M-+" 'ffi-buffer-zoom-in)
  ("M--" 'ffi-buffer-zoom-out))

(define-keyscheme emacs-keyscheme
  "Emacs-style key bindings."
  ("C-x C-c" 'quit)
  ("C-x k" 'delete-current-window)
  ("C-x C-b" 'switch-to-buffer)
  ("C-x b" 'switch-to-buffer)
  ("M-x" 'execute-command)
  ("C-g" 'abort)
  ("C-s" 'isearch-forward)
  ("C-r" 'isearch-backward)
  ("M-<" 'history-backwards)
  ("M->" 'history-forwards))

(define-keyscheme vi-keyscheme
  "Vi-style key bindings."
  ("j" 'scroll-up)
  ("k" 'scroll-down)
  ("gg" 'scroll-to-top)
  ("G" 'scroll-to-bottom)
  ("H" 'history-backwards)
  ("L" 'history-forwards)
  ("t" 'open)
  ("d" 'delete-current-window)
  (":" 'execute-command))

;;; ============================================================================
;;; Key scheme switching for modes
;;; ============================================================================

(export-always 'enable-keyscheme-for-mode)
(defun enable-keyscheme-for-mode (mode keyscheme)
  "Enable KEYSCHEME when MODE is active.
This associates a keyscheme with a mode."
  (let ((mode-sym (if (mode-p mode)
                      (slot-value mode 'name)
                      mode))
        (keyscheme (if (keyscheme-p keyscheme)
                       keyscheme
                       (find-keyscheme keyscheme))))
    (when (and mode-sym keyscheme)
      (setf (gethash mode-sym *mode-keyscheme-map*) keyscheme))))

(defvar *mode-keyscheme-map* (make-hash-table :test #'eq)
  "Map of modes to their associated keyschemes.")

(export-always 'get-keyscheme-for-mode)
(defun get-keyscheme-for-mode (mode)
  "Get the keyscheme associated with MODE."
  (let ((mode-sym (if (mode-p mode)
                      (slot-value mode 'name)
                      mode)))
    (gethash mode-sym *mode-keyscheme-map*)))

;;; ============================================================================
;;; Key parsing utilities
;;; ============================================================================

(export-always 'key-string-to-event)
(defun key-string-to-event (key-string)
  "Convert KEY-STRING to a key event specification.
Handles modifiers: C- (Control), M- (Meta/Alt), S- (Shift), s- (Super)"
  (let ((parts (str:split " " key-string :omit-nulls t))
        (events nil))
    (dolist (part parts)
      (let ((modifiers nil)
            (key part))
        ;; Extract modifiers
        (loop
          (cond
            ((str:starts-with-p "C-" key)
             (push :control modifiers)
             (setf key (subseq key 2)))
            ((str:starts-with-p "M-" key)
             (push :meta modifiers)
             (setf key (subseq key 2)))
            ((str:starts-with-p "S-" key)
             (push :shift modifiers)
             (setf key (subseq key 2)))
            ((str:starts-with-p "s-" key)
             (push :super modifiers)
             (setf key (subseq key 2)))
            (t (return))))
        ;; Normalize key name
        (setf key (normalize-key-name key))
        (push (cons key modifiers) events)))
    (nreverse events)))

(defun normalize-key-name (key)
  "Normalize special key names."
  (let ((upper (string-upcase key)))
    (cond
      ((member upper '("RET" "RETURN" "ENTER") :test #'string=) :ret)
      ((member upper '("SPC" "SPACE") :test #'string=) :space)
      ((member upper '("TAB") :test #'string=) :tab)
      ((member upper '("ESC" "ESCAPE") :test #'string=) :esc)
      ((member upper '("BS" "BACKSPACE") :test #'string=) :backspace)
      ((member upper '("DEL" "DELETE") :test #'string=) :delete)
      ((member upper '("INS" "INSERT") :test #'string=) :insert)
      ((member upper '("HOME") :test #'string=) :home)
      ((member upper '("END") :test #'string=) :end)
      ((member upper '("PGUP" "PAGE-UP") :test #'string=) :pageup)
      ((member upper '("PGDN" "PAGE-DOWN") :test #'string=) :pagedown)
      ((member upper '("UP") :test #'string=) :up)
      ((member upper '("DOWN") :test #'string=) :down)
      ((member upper '("LEFT") :test #'string=) :left)
      ((member upper '("RIGHT") :test #'string=) :right)
      ((= (length key) 1) (char-upcase (char key 0)))
      (t (string-downcase key)))))

(export-always 'event-to-key-string)
(defun event-to-key-string (event)
  "Convert a key event specification to a string.
EVENT is a cons of (key . modifiers)."
  (let ((key (car event))
        (modifiers (cdr event)))
    (concatenate 'string
                 (when (member :shift modifiers) "S-")
                 (when (member :control modifiers) "C-")
                 (when (member :meta modifiers) "M-")
                 (when (member :super modifiers) "s-")
                 (cond
                   ((eq key :ret) "RET")
                   ((eq key :space) "SPC")
                   ((eq key :tab) "TAB")
                   ((eq key :esc) "ESC")
                   ((eq key :backspace) "BS")
                   ((eq key :delete) "DEL")
                   ((eq key :insert) "INS")
                   ((eq key :home) "HOME")
                   ((eq key :end) "END")
                   ((eq key :pageup) "PGUP")
                   ((eq key :pagedown) "PGDN")
                   ((eq key :up) "UP")
                   ((eq key :down) "DOWN")
                   ((eq key :left) "LEFT")
                   ((eq key :right) "RIGHT")
                   ((characterp key) (string key))
                   (t (string key))))))
