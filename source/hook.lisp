;;;; hook.lisp - Hook system for mnyxt (self-contained implementation)
;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Self-contained hook implementation
;;; This provides the same API as the 'hooks' library but is self-contained
;;; ============================================================================

;;; Hook class
(defclass hook ()
  ((name
    :initarg :name
    :initform nil
    :accessor name
    :type (or symbol null)
    :documentation "Name of the hook.")
   (handlers
    :initarg :handlers
    :initform nil
    :accessor handlers
    :type list
    :documentation "List of handlers in this hook.")
   (hook-documentation
    :initarg :hook-documentation
    :initform nil
    :accessor hook-documentation
    :type (or string null)
    :documentation "Documentation string for the hook."))
  (:documentation "A hook that can have multiple handlers attached."))

;;; Handler class
(defclass handler ()
  ((fn
    :initarg :fn
    :initform nil
    :accessor fn
    :type (or function null)
    :documentation "The handler function.")
   (name
    :initarg :name
    :initform nil
    :accessor handler-name
    :type (or symbol null)
    :documentation "Name of the handler for identification.")
   (enabled-p
    :initarg :enabled-p
    :initform t
    :accessor enabled-p
    :type boolean
    :documentation "Whether the handler is enabled."))
  (:documentation "A hook handler with name and enabled state."))

;; Export class names
(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(hook handler)))

;;; Hook type definition macro
(export-always 'define-hook-type)
(defmacro define-hook-type (name lambda-list &optional docstring)
  "Define a new hook type with NAME and LAMBDA-LIST.
The LAMBDA-LIST specifies the arguments that hook handlers will receive.

Example:
  (define-hook-type browser (function (browser))
    \"Hook acting on browser instances.\")"
  (declare (ignore name lambda-list docstring))
  nil)

;;; Handler creation
(export-always 'make-handler)
(defun make-handler (fn &key (name nil))
  "Create a new handler with function FN and optional NAME."
  (make-instance 'handler :fn fn :name name))

;;; Add handler to hook
(export-always 'add-hook)
(defun add-hook (hook handler &optional (at-end t))
  "Add HANDLER to HOOK.
If AT-END is T, add to the end; otherwise add to the beginning."
  (if at-end
      (setf (slot-value hook 'handlers)
            (append (slot-value hook 'handlers) (list handler)))
      (push handler (slot-value hook 'handlers)))
  hook)

;;; Remove handler from hook
(export-always 'remove-hook)
(defun remove-hook (hook handler)
  "Remove HANDLER from HOOK."
  (setf (slot-value hook 'handlers)
        (remove handler (slot-value hook 'handlers)))
  hook)

;;; Run hook
(export-always 'run-hook)
(defun run-hook (hook &rest args)
  "Run HOOK with ARGS.
Returns the results from all handlers."
  (let ((results nil))
    (dolist (handler (slot-value hook 'handlers))
      (when (and (slot-value handler 'enabled-p)
                 (slot-value handler 'fn))
        (push (apply (slot-value handler 'fn) args) results)))
    (nreverse results)))

;;; Run hook until failure
(export-always 'run-hook-until-failure)
(defun run-hook-until-failure (hook &rest args)
  "Run HOOK with ARGS until a handler returns NIL."
  (dolist (handler (slot-value hook 'handlers))
    (when (and (slot-value handler 'enabled-p)
               (slot-value handler 'fn))
      (unless (apply (slot-value handler 'fn) args)
        (return-from run-hook-until-failure nil))))
  t)

;;; Run hook until success
(export-always 'run-hook-until-success)
(defun run-hook-until-success (hook &rest args)
  "Run HOOK with ARGS until a handler returns non-NIL."
  (dolist (handler (slot-value hook 'handlers))
    (when (and (slot-value handler 'enabled-p)
               (slot-value handler 'fn))
      (let ((result (apply (slot-value handler 'fn) args)))
        (when result
          (return-from run-hook-until-success result)))))
  nil)

;;; Handler management
(export-always 'enable-handler)
(defun enable-handler (handler)
  "Enable HANDLER."
  (setf (slot-value handler 'enabled-p) t)
  handler)

(export-always 'disable-handler)
(defun disable-handler (handler)
  "Disable HANDLER."
  (setf (slot-value handler 'enabled-p) nil)
  handler)

(export-always 'toggle-handler)
(defun toggle-handler (handler)
  "Toggle HANDLER enabled state."
  (setf (slot-value handler 'enabled-p)
        (not (slot-value handler 'enabled-p)))
  handler)

;;; Hook utilities
(export-always 'handlers)
(defun handlers (hook)
  "Return the list of handlers in HOOK."
  (slot-value hook 'handlers))

(export-always 'clear-hook)
(defun clear-hook (hook)
  "Remove all handlers from HOOK."
  (setf (slot-value hook 'handlers) nil)
  hook)

(export-always 'hook-empty-p)
(defun hook-empty-p (hook)
  "Return T if HOOK has no handlers."
  (null (slot-value hook 'handlers)))

(export-always 'hook-size)
(defun hook-size (hook)
  "Return the number of handlers in HOOK."
  (length (slot-value hook 'handlers)))

;;; Hook creation helper
(export-always 'make-hook)
(defun make-hook (&key name hook-documentation)
  "Create a new hook instance."
  (make-instance 'hook :name name :hook-documentation hook-documentation))

;;; ============================================================================
;;; Specialized hook types for different subsystems
;;; These are all subclasses of hook for type-specific behavior
;;; ============================================================================

;; Hook types for browser operations
(defclass hook-browser (hook)
  ()
  (:documentation "Hook type for browser-level events."))

;; Hook types for window operations
(defclass hook-window (hook)
  ()
  (:documentation "Hook type for window-level events."))

;; Hook type for window-buffer operations
(defclass hook-window-buffer (hook)
  ()
  (:documentation "Hook type for window-buffer events."))

;; Hook types for buffer operations
(defclass hook-buffer (hook)
  ()
  (:documentation "Hook type for buffer-level events."))

;; Hook type for resource loading
(defclass hook-resource (hook)
  ()
  (:documentation "Hook type for resource loading events."))

;; Hook type for keymaps-buffer events
(defclass hook-keymaps-buffer (hook)
  ()
  (:documentation "Hook type for keymaps-buffer events."))

;; Hook type for url->url events
(defclass hook-url->url (hook)
  ()
  (:documentation "Hook type for url->url events."))

;; Hook type for prompt-buffer events
(defclass hook-prompt-buffer (hook)
  ()
  (:documentation "Hook type for prompt-buffer events."))

;; Export class names
(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(hook-browser hook-window hook-window-buffer hook-buffer
         hook-resource hook-keymaps-buffer hook-url->url hook-prompt-buffer)))
