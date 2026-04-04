;;;; utilities.lisp - Utility functions and macros for mnyxt
;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Export helper - must be defined first
;;; ============================================================================

(defmacro export-always (symbol &optional (package (symbol-package symbol)))
  "Export SYMBOL from PACKAGE, ensuring it's exported even during compilation."
  `(eval-when (:compile-toplevel :load-toplevel :execute)
     (export ',symbol ,package)))

;;; ============================================================================
;;; Global state
;;; ============================================================================

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defvar *headless-p* nil
    "Whether to run in headless mode (no GUI).")
  (defvar *run-from-repl-p* t
    "Whether Nyxt is being run from a REPL.")
  (defvar *options* '()
    "Command-line options plist."))

(export-always *headless-p*)
(export-always *run-from-repl-p*)
(export-always *options*)

;;; ============================================================================
;;; Debugging and logging
;;; ============================================================================

(defun echo (format-string &rest args)
  "Display a message to the user with FORMAT-STRING and ARGS.
Similar to Emacs's `message' function."
  (let ((message (apply #'format nil format-string args)))
    ;; In a full implementation, this would update the message buffer
    (format t "~&[ECHO] ~a~%" message)
    message))

(export-always echo)

(defun echo-info (format-string &rest args)
  "Display an informational message."
  (apply #'echo (concatenate 'string "[INFO] " format-string) args))

(export-always echo-info)

(defun echo-warning (format-string &rest args)
  "Display a warning message."
  (let ((message (apply #'format nil format-string args)))
    (format t "~&[WARNING] ~a~%" message)
    message))

(export-always echo-warning)

(defun echo-error (format-string &rest args)
  "Display an error message."
  (let ((message (apply #'format nil format-string args)))
    (format t "~&[ERROR] ~a~%" message)
    message))

(export-always echo-error)

;;; ============================================================================
;;; Current object accessors
;;; ============================================================================

(defvar *current-buffer* nil
  "The currently active buffer.")

(defvar *current-window* nil
  "The currently active window.")

(defvar *current-prompt-buffer* nil
  "The currently active prompt buffer.")

(export-always *current-buffer*)
(export-always *current-window*)
(export-always *current-prompt-buffer*)

(defun current-buffer ()
  "Return the current buffer."
  *current-buffer*)

(export-always current-buffer)

(defun (setf current-buffer) (value)
  "Set the current buffer."
  (setq *current-buffer* value))

(export-always (setf current-buffer))

(defun current-window ()
  "Return the current window."
  *current-window*)

(export-always current-window)

(defun (setf current-window) (value)
  "Set the current window."
  (setq *current-window* value))

(export-always (setf current-window))

(defun current-prompt-buffer ()
  "Return the current prompt buffer."
  *current-prompt-buffer*)

(export-always current-prompt-buffer)

(defun (setf current-prompt-buffer) (value)
  "Set the current prompt buffer."
  (setq *current-prompt-buffer* value))

(export-always (setf current-prompt-buffer))

;;; ============================================================================
;;; Context macros
;;; ============================================================================

(defmacro with-current-buffer ((buffer) &body body)
  "Execute BODY with BUFFER as the current buffer."
  `(let ((*current-buffer* ,buffer))
     ,@body))

(export-always with-current-buffer)

(defmacro with-current-window ((window) &body body)
  "Execute BODY with WINDOW as the current window."
  `(let ((*current-window* ,window))
     ,@body))

(export-always with-current-window)

(defmacro with-current-prompt-buffer ((prompt-buffer) &body body)
  "Execute BODY with PROMPT-BUFFER as the current prompt buffer."
  `(let ((*current-prompt-buffer* ,prompt-buffer))
     ,@body))

(export-always with-current-prompt-buffer)

;;; ============================================================================
;;; String utilities
;;; ============================================================================

(defun string-emptyp (s)
  "Return T if S is an empty string or NIL."
  (or (null s) (string= s "")))

(export-always string-emptyp)

(defun string-empty-p (s)
  "Alias for STRING-EMPTYP."
  (string-emptyp s))

(export-always string-empty-p)

;;; ============================================================================
;;; Pathname utilities
;;; ============================================================================

(defun ensure-directory-pathname (path)
  "Ensure PATH ends with a directory separator."
  (let ((path (pathname path)))
    (make-pathname :directory (append (pathname-directory path) '(""))
                   :name nil
                   :type nil)))

(export-always ensure-directory-pathname)

;;; ============================================================================
;;; Class utilities
;;; ============================================================================

(defmacro define-class (name superclasses slots &rest options)
  "Define a class with named slots and default values.
This is a simplified version of Nyxt's define-class macro."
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
        ;; Build slot definition
        (let ((slot-def `(,slot-name)))
          (when slot-initform
            (push `:initform ,slot-initform slot-def))
          (when slot-type
            (push `:type ,slot-type slot-def))
          (when slot-doc
            (push `:documentation ,slot-doc slot-def))
          (when slot-reader
            (push `:reader ,slot-reader slot-def))
          (when slot-writer
            (push `:writer ,slot-writer slot-def))
          (when slot-accessor
            (push `:accessor ,slot-accessor slot-def))
          (push (nreverse slot-def) slot-defs))))
    ;; Build class definition
    (let ((exports-for-class
           (when export-class-p
             `((export ',(intern (symbol-name name) (symbol-package name)))))
          (exports-for-accessors
           (when export-accessors-p
             (let ((exports nil))
               (dolist (slot slots)
                 (let ((accessor nil)
                       (reader nil)
                       (writer nil))
                   ;; Find accessor/reader/writer
                   (when (and (listp slot) (cddr slot))
                     (loop for (key val) on (cddr slot) by #'cddr do
                       (case key
                         (:accessor (setf accessor val))
                         (:reader (setf reader val))
                         (:writer (setf writer val)))))
                   (when accessor
                     (push `(export ',(intern (symbol-name accessor) (symbol-package name))) exports))
                   (when reader
                     (push `(export ',(intern (symbol-name reader) (symbol-package name))) exports))
                   (when writer
                     (push `(export ',(intern (symbol-name writer) (symbol-package name))) exports))))
               exports)))
          (exports-for-predicate
           (when export-predicate-p
             `((export ',(intern (concatenate 'string (symbol-name name) "-P")
                                       (symbol-package name))))))
      `(eval-when (:compile-toplevel :load-toplevel :execute)
         (defclass ,name ,(if (listp superclasses) superclasses (list superclasses))
           ,(nreverse slot-defs)
           ,@(when documentation `((:documentation ,documentation)))
           ,@(when (not (eq metaclass 'standard-class))
               `((:metaclass ,metaclass)))
           ,@class-options)
         ,@exports-for-class
         ,@exports-for-accessors
         ,@exports-for-predicate))))

(export-always define-class)
