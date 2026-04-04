;;;; hook.lisp - Hook system for mnyxt (self-contained implementation)
;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Self-contained hook implementation
;;; This provides the same API as the 'hooks' library but is self-contained
;;; ============================================================================

;;; Hook class
(define-class hook ()
  ((name
    nil
    :type (or symbol null)
    :documentation "Name of the hook.")
   (handlers
    nil
    :type list
    :documentation "List of handlers in this hook.")
   (documentation
    nil
    :type (or string null)
    :documentation "Documentation string for the hook."))
  (:export-class-name-p t)
  (:export-accessor-names-p t)
  (:documentation "A hook that can have multiple handlers attached."))

;;; Handler class
(define-class handler ()
  ((fn
    nil
    :type (or function null)
    :documentation "The handler function.")
   (name
    nil
    :type (or symbol null)
    :documentation "Name of the handler for identification.")
   (enabled-p
    t
    :type boolean
    :documentation "Whether the handler is enabled."))
  (:export-class-name-p t)
  (:export-accessor-names-p t)
  (:documentation "A hook handler with name and enabled state."))

;;; Hook type definition macro
(export-always 'define-hook-type)
(defmacro define-hook-type (name lambda-list &optional docstring)
  "Define a new hook type with NAME and LAMBDA-LIST.
The LAMBDA-LIST specifies the arguments that hook handlers will receive.

Example:
  (define-hook-type browser (function (browser))
    \"Hook acting on browser instances.\")"
  `(progn
     (defun ,(intern (format nil "~a-DOCUMENTATION" name)) ()
       ,docstring)
     ',name))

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
      (let ((result (apply (slot-value handler 'fn) args)))
        (unless result
          (return-from run-hook-until-failure nil)))))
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
(defun make-hook (&key name documentation)
  "Create a new hook instance."
  (make-instance 'hook :name name :documentation documentation))
