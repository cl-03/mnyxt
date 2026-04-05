;;;; mode.lisp - Mode system for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Mode class
;;; ============================================================================

(defclass mode ()
  ((name
    :initarg :name
    :initform nil
    :accessor name
    :type (or symbol null)
    :documentation "Name of the mode.")
   (glyph
    :initarg :glyph
    :initform nil
    :accessor glyph
    :type (or string null)
    :documentation "Short string displayed in the status bar for this mode.")
   (visible-in-status-p
    :initarg :visible-in-status-p
    :initform t
    :accessor visible-in-status-p
    :type boolean
    :documentation "Whether this mode is shown in the status bar.")
   (buffer
    :initarg :buffer
    :initform nil
    :accessor buffer
    :type (or null buffer)
    :documentation "The buffer this mode is attached to.")
   (enabled-p
    :initarg :enabled-p
    :initform nil
    :accessor enabled-p
    :type boolean
    :documentation "Whether the mode is enabled.")
   (enable-hook
    :initarg :enable-hook
    :initform (make-instance 'hook)
    :accessor enable-hook
    :type hook
    :documentation "Hook run when enabling the mode.")
   (disable-hook
    :initarg :disable-hook
    :initform (make-instance 'hook)
    :accessor disable-hook
    :type hook
    :documentation "Hook run when disabling the mode.")
   (keyscheme-map
    :initarg :keyscheme-map
    :initform nil
    :accessor keyscheme-map
    :type (or null hash-table)
    :documentation "Key scheme map for this mode."))
  (:documentation "A mode that can be enabled/disabled on buffers.
Modes are the primary way to extend mnyxt's behavior."))

;; Export class name
(eval-when (:compile-toplevel :load-toplevel :execute)
  (export 'mode))

;;; ============================================================================
;;; Mode methods
;;; ============================================================================

(defmethod print-object ((mode mode) stream)
  "Print mode representation."
  (print-unreadable-object (mode stream :type t)
    (format stream "~a ~:[(disabled)~;~]"
            (or (slot-value mode 'name) 'anonymous)
            (slot-value mode 'enabled-p))))

(defmethod enable ((mode mode) &key &allow-other-keys)
  "Enable MODE.
Run the enable-hook after enabling."
  (setf (slot-value mode 'enabled-p) t)
  (run-hook (slot-value mode 'enable-hook) mode)
  mode)

(defmethod disable ((mode mode) &key &allow-other-keys)
  "Disable MODE.
Run the disable-hook before disabling."
  (run-hook (slot-value mode 'disable-hook) mode)
  (setf (slot-value mode 'enabled-p) nil)
  mode)

(defmethod toggle ((mode mode) &key &allow-other-keys)
  "Toggle MODE enabled state."
  (if (slot-value mode 'enabled-p)
      (disable mode)
      (enable mode)))

;;; ============================================================================
;;; Define mode macro
;;; ============================================================================

(export-always 'define-mode)
(defmacro define-mode (name (&rest superclasses) &body body)
  "Define a new mode class with NAME.

SYNTAX:
  (define-mode name (&rest superclasses)
    \"Documentation string.\"
    slot-options
    &body body)

SLOT-OPTIONS is a list of (option-name value) pairs.
Recognized options: visible-in-status-p, glyph, keyscheme-map

Example:
  (define-mode my-mode ()
    \"My custom mode.\"
    ((visible-in-status-p t)
     (glyph \"M\")))"
  (let ((docstring nil)
        (slots nil)
        (mode-body nil))
    ;; Parse body - first element might be docstring, followed by slot options
    (dolist (item body)
      (cond
        ;; Docstring
        ((and (stringp item) (null docstring))
         (setf docstring item))
        ;; Slot options (list starting with known option names)
        ((and (listp item) (member (car item) '(visible-in-status-p glyph keyscheme-map)))
         (case (car item)
           (visible-in-status-p (push `(visible-in-status-p ,(cadr item)) slots))
           (glyph (push `(glyph ,(cadr item)) slots))
           (keyscheme-map (push `(keyscheme-map ,@(cdr item)) slots))))
        ;; List of slot options
        ((and (listp item) (listp (car item)) (member (caar item) '(visible-in-status-p glyph keyscheme-map)))
         (dolist (opt item)
           (case (car opt)
             (visible-in-status-p (push `(visible-in-status-p ,(cadr opt)) slots))
             (glyph (push `(glyph ,(cadr opt)) slots))
             (keyscheme-map (push `(keyscheme-map ,@(cdr opt)) slots)))))
        ;; Everything else goes to mode body
        (t (push item mode-body))))
    ;; Build class definition
    `(progn
       (define-class ,name ,(if superclasses superclasses '(mode))
         (,@slots)
         ,@(when docstring `((:documentation ,docstring)))
         (:export-class-name-p t)
         (:export-accessor-names-p t))

       ;; Export mode predicate
       (export-always ',(intern (concatenate 'string (symbol-name name) "-P")))

       ;; Default enable/disable methods can be specialized by users
       ,@mode-body

       ',name)))

;;; ============================================================================
;;; Mode management
;;; ============================================================================

(export-always 'enable-modes*)
(defun enable-modes* (modes buffer &key (quiet nil))
  "Enable MODES on BUFFER.
MODES can be a list of mode symbols or instances.
If QUIET is T, don't show a message."
  (let ((modes (if (listp modes) modes (list modes))))
    (dolist (mode-spec modes)
      (let ((mode (if (mode-p mode-spec)
                      mode-spec
                      (make-instance mode-spec :buffer buffer))))
        (setf (slot-value mode 'buffer) buffer)
        (enable mode)
        (unless quiet
          (echo-info "Enabled mode: ~a" (slot-value mode 'name))))))
  buffer)

(export-always 'disable-modes*)
(defun disable-modes* (modes buffer &key (quiet nil))
  "Disable MODES on BUFFER.
MODES can be a list of mode symbols or instances.
If QUIET is T, don't show a message."
  (let ((modes (if (listp modes) modes (list modes))))
    (dolist (mode-spec modes)
      (let ((mode (if (symbolp mode-spec)
                      (find-submode mode-spec buffer)
                      mode-spec)))
        (when mode
          (disable mode)
          (unless quiet
            (echo-info "Disabled mode: ~a" (slot-value mode 'name)))))))
  buffer)

(export-always 'find-submode)
(defun find-submode (mode-symbol buffer)
  "Find the instance of MODE-SYMBOL attached to BUFFER."
  (let ((buffer (if (buffer-p buffer) buffer (current-buffer))))
    (when buffer
      (find-if (lambda (mode)
                 (eq (class-name (class-of mode)) mode-symbol))
               (modes buffer)))))

(export-always 'enabled-modes)
(defun enabled-modes (buffer)
  "Return the list of enabled modes on BUFFER."
  (remove-if-not (lambda (mode)
                   (slot-value mode 'enabled-p))
                 (modes buffer)))

(export-always 'mode-enabled-p)
(defun mode-enabled-p (mode-symbol buffer)
  "Return T if MODE-SYMBOL is enabled on BUFFER."
  (let ((mode (find-submode mode-symbol buffer)))
    (and mode (slot-value mode 'enabled-p))))

;;; ============================================================================
;;; Default mode
;;; ============================================================================

(define-mode base-mode ()
  "Base mode that is always enabled.
Provides fundamental key bindings and behaviors."
  ((visible-in-status-p nil)
   (glyph "B")))
