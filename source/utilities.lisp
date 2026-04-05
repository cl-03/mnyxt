;;;; utilities.lisp - Utility functions and macros for mnyxt
;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Global state
;;; ============================================================================

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defvar *headless-p* nil
    "Whether to run in headless mode (no GUI).")
  (defvar *run-from-repl-p* t
    "Whether Nyxt is being run from a REPL.")
  (defvar *options* '()
    "Command-line options plist.")
  (defvar *current-buffer* nil
    "The currently active buffer.")
  (defvar *current-window* nil
    "The currently active window.")
  (defvar *current-prompt-buffer* nil
    "The currently active prompt buffer."))

;;; ============================================================================
;;; Current object accessors (for window and prompt-buffer)
;;; current-buffer is defined in buffer.lisp with special fallback behavior
;;; ============================================================================

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export 'current-window)
  (export '(setf current-window))
  (export 'current-prompt-buffer)
  (export '(setf current-prompt-buffer)))

(defun current-window ()
  "Return the current window."
  *current-window*)

(defun (setf current-window) (value)
  "Set the current window."
  (setq *current-window* value))

(defun current-prompt-buffer ()
  "Return the current prompt buffer."
  *current-prompt-buffer*)

(defun (setf current-prompt-buffer) (value)
  "Set the current prompt buffer."
  (setq *current-prompt-buffer* value))

;;; ============================================================================
;;; Debugging and logging
;;; ============================================================================

(defun echo (format-string &rest args)
  "Display a message to the user with FORMAT-STRING and ARGS."
  (let ((message (apply #'format nil format-string args)))
    (format t "~&[ECHO] ~a~%" message)
    message))

(defun echo-info (format-string &rest args)
  "Display an informational message."
  (echo (concatenate 'string "[INFO] " format-string) args))

(defun echo-warning (format-string &rest args)
  "Display a warning message."
  (let ((message (apply #'format nil format-string args)))
    (format t "~&[WARNING] ~a~%" message)
    message))

(defun echo-error (format-string &rest args)
  "Display an error message."
  (let ((message (apply #'format nil format-string args)))
    (format t "~&[ERROR] ~a~%" message)
    message))

;;; ============================================================================
;;; Context macros
;;; ============================================================================

(defmacro with-current-buffer ((buffer) &body body)
  "Execute BODY with BUFFER as the current buffer."
  `(let ((*current-buffer* ,buffer))
     ,@body))

(defmacro with-current-window ((window) &body body)
  "Execute BODY with WINDOW as the current window."
  `(let ((*current-window* ,window))
     ,@body))

(defmacro with-current-prompt-buffer ((prompt-buffer) &body body)
  "Execute BODY with PROMPT-BUFFER as the current prompt buffer."
  `(let ((*current-prompt-buffer* ,prompt-buffer))
     ,@body))

;;; ============================================================================
;;; String utilities
;;; ============================================================================

(defun string-emptyp (s)
  "Return T if S is an empty string or NIL."
  (or (null s) (string= s "")))

(defun string-empty-p (s)
  "Alias for STRING-EMPTYP."
  (string-emptyp s))

;;; ============================================================================
;;; Pathname utilities
;;; ============================================================================

(defun ensure-directory-pathname (path)
  "Ensure PATH ends with a directory separator."
  (let ((path (pathname path)))
    (make-pathname :directory (append (pathname-directory path) '(""))
                   :name nil
                   :type nil)))

;;; ============================================================================
;;; Class utilities
;;; ============================================================================

(defmacro define-class (name superclasses slots &rest options)
  "Define a class with named slots and default values."
  (let ((class-options nil)
        (slot-defs nil)
        (export-class-p nil)
        (export-accessors-p nil)
        (export-predicate-p nil)
        (metaclass 'standard-class)
        (documentation nil))
    ;; Parse options
    (dolist (opt options)
      (cond
        ((eq (car opt) :export-class-name-p)
         (setf export-class-p (cadr opt)))
        ((eq (car opt) :export-accessor-names-p)
         (setf export-accessors-p (cadr opt)))
        ((eq (car opt) :export-predicate-name-p)
         (setf export-predicate-p (cadr opt)))
        ((eq (car opt) :metaclass)
         (setf metaclass (cadr opt)))
        ((eq (car opt) :documentation)
         (setf documentation (cadr opt)))
        (t (push opt class-options))))
    ;; Process slots
    (dolist (slot slots)
      (let ((slot-name (car slot))
            (slot-initform (when (and (listp slot) (cadr slot)) (cadr slot)))
            (slot-type nil)
            (slot-doc nil)
            (slot-reader nil)
            (slot-writer nil)
            (slot-accessor nil))
        ;; Parse slot options
        (when (and (listp slot) (cddr slot))
          (loop for (key val) on (cddr slot) by #'cddr do
            (case key
              (:type (setf slot-type val))
              (:documentation (setf slot-doc val))
              (:reader (setf slot-reader val))
              (:writer (setf slot-writer val))
              (:accessor (setf slot-accessor val)))))
        ;; Auto-generate accessor if :export-accessor-names-p is set and no accessor specified
        (when (and export-accessors-p (null slot-accessor) (null slot-reader))
          (setf slot-accessor slot-name))
        ;; Build slot definition
        (let ((slot-def `(,slot-name)))
          ;; Add initarg for keyword initialization
          (push :initarg slot-def)
          (push (intern (symbol-name slot-name) :keyword) slot-def)
          (when slot-initform
            (push :initform slot-def)
            (push slot-initform slot-def))
          (when slot-type
            (push :type slot-def)
            (push slot-type slot-def))
          (when slot-doc
            (push :documentation slot-def)
            (push slot-doc slot-def))
          (when slot-reader
            (push :reader slot-def)
            (push slot-reader slot-def))
          (when slot-writer
            (push :writer slot-def)
            (push slot-writer slot-def))
          (when slot-accessor
            (push :accessor slot-def)
            (push slot-accessor slot-def))
          (push (nreverse slot-def) slot-defs))))
    ;; Build export forms
    (let ((export-forms nil))
      (when export-class-p
        (push `(export (quote ,(intern (symbol-name name) (symbol-package name)))) export-forms))
      (when export-accessors-p
        (dolist (slot slots)
          (let ((accessor nil)
                (reader nil)
                (writer nil)
                (slot-name (car slot)))
            (when (and (listp slot) (cddr slot))
              (loop for (key val) on (cddr slot) by #'cddr do
                (case key
                  (:accessor (setf accessor val))
                  (:reader (setf reader val))
                  (:writer (setf writer val)))))
            ;; Auto-generate accessor name if not specified
            (when (and (null accessor) (null reader))
              (setf accessor slot-name))
            (when accessor
              (push `(export (quote ,(intern (symbol-name accessor) (symbol-package name)))) export-forms))
            (when reader
              (push `(export (quote ,(intern (symbol-name reader) (symbol-package name)))) export-forms))
            (when writer
              (push `(export (quote ,(intern (symbol-name writer) (symbol-package name)))) export-forms)))))
      (when export-predicate-p
        (push `(export (quote ,(intern (concatenate 'string (symbol-name name) "-P")
                                              (symbol-package name)))) export-forms))
      ;; Build class definition
      `(eval-when (:compile-toplevel :load-toplevel :execute)
         (defclass ,name ,(if (listp superclasses) superclasses (list superclasses))
           ,(nreverse slot-defs)
           ,@(when documentation `((:documentation ,documentation)))
           ,@(when (not (eq metaclass 'standard-class))
               `((:metaclass ,metaclass)))
           ,@class-options)
         ,@export-forms))))

;;; ============================================================================
;;; Export utilities
;;; ============================================================================

(defmacro export-always (symbols)
  "Export SYMBOLS from the current package at compile-time, load-time, and execute-time.
SYMBOLS can be a single symbol or a list of symbols."
  (let* ((symbols-list (if (listp symbols)
                           (if (and (eq (car symbols) 'quote) (null (cddr symbols)))
                               (list (cadr symbols))
                               symbols)
                           (list symbols)))
         (export-forms nil))
    (dolist (s symbols-list)
      (if (and (listp s) (eq (car s) 'setf))
          (push `(export '(setf ,(cadr s))) export-forms)
          (push `(export ',s) export-forms)))
    `(eval-when (:compile-toplevel :load-toplevel :execute)
       ,@export-forms)))
