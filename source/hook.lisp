;;;; hook.lisp - Hook system for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;; Use the hooks library
(eval-when (:compile-toplevel :load-toplevel :execute)
  (ql:quickload '(:hooks) :silent t))

(import-from #:hooks)

;;; ============================================================================
;;; Hook type definition
;;; ============================================================================

(export-always 'define-hook-type)
(defmacro define-hook-type (name lambda-list &optional docstring)
  "Define a new hook type with NAME and LAMBDA-LIST.
The LAMBDA-LIST specifies the arguments that hook handlers will receive.

Example:
  (define-hook-type browser (function (browser))
    \"Hook acting on browser instances.\")"
  `(hooks:define-hook-type ,name ,lambda-list ,docstring))

;;; ============================================================================
;;; Handler class
;;; ============================================================================

(define-class handler (hooks:handler)
  ((name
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

(defmethod hooks:call-handler ((handler handler) &rest args)
  "Call the handler's function with ARGS if enabled."
  (when (slot-value handler 'enabled-p)
    (apply (hooks:fn handler) args)))

;;; ============================================================================
;;; Handler management
;;; ============================================================================

(export-always 'make-handler)
(defun make-handler (fn &key (name nil))
  "Create a new handler with function FN and optional NAME."
  (make-instance 'handler :fn fn :name name))

(export-always 'add-hook)
(defun add-hook (hook handler &optional (at-end t))
  "Add HANDLER to HOOK.
If AT-END is T, add to the end; otherwise add to the beginning."
  (hooks:add-hook hook handler at-end))

(export-always 'remove-hook)
(defun remove-hook (hook handler)
  "Remove HANDLER from HOOK."
  (hooks:remove-hook hook handler))

(export-always 'run-hook)
(defun run-hook (hook &rest args)
  "Run HOOK with ARGS.
Returns the results from all handlers."
  (apply #'hooks:run-hook hook args))

(export-always 'run-hook-with-args)
(defun run-hook-with-args (hook &rest args)
  "Run HOOK with ARGS, ignoring return values."
  (apply #'hooks:run-hook hook args))

(export-always 'run-hook-with-args-until-failure)
(defun run-hook-with-args-until-failure (hook &rest args)
  "Run HOOK with ARGS until a handler returns NIL."
  (apply #'hooks:run-hook-until-failure hook args))

(export-always 'run-hook-with-args-until-success)
(defun run-hook-with-args-until-success (hook &rest args)
  "Run HOOK with ARGS until a handler returns non-NIL."
  (apply #'hooks:run-hook-until-success hook args))

;;; ============================================================================
;;; Handler enable/disable
;;; ============================================================================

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

;;; ============================================================================
;;; Hook utilities
;;; ============================================================================

(export-always 'handlers)
(defun handlers (hook)
  "Return the list of handlers in HOOK."
  (hooks:handlers hook))

(export-always 'clear-hook)
(defun clear-hook (hook)
  "Remove all handlers from HOOK."
  (setf (hooks:handlers hook) nil)
  hook)

(export-always 'hook-empty-p)
(defun hook-empty-p (hook)
  "Return T if HOOK has no handlers."
  (null (hooks:handlers hook)))

(export-always 'hook-size)
(defun hook-size (hook)
  "Return the number of handlers in HOOK."
  (length (hooks:handlers hook)))

;;; ============================================================================
;;; Predefined hook types
;;; ============================================================================

;; Browser hooks
(define-hook-type browser (function (browser))
  "Hook acting on browser instances.")

(define-hook-type hook-browser ()
  "Hook acting on browser instances (void return).")

;; Window hooks
(define-hook-type window (function (window))
  "Hook acting on window instances.")

(define-hook-type hook-window ()
  "Hook acting on window instances (void return).")

(define-hook-type window-buffer (function (window buffer))
  "Hook acting on window and buffer.")

(define-hook-type hook-window-buffer ()
  "Hook acting on window and buffer (void return).")

;; Buffer hooks
(define-hook-type buffer (function (buffer))
  "Hook acting on buffer instances.")

(define-hook-type hook-buffer ()
  "Hook acting on buffer instances (void return).")

;; Mode hooks
(define-hook-type mode (function (mode))
  "Hook acting on mode instances.")

(define-hook-type hook-mode ()
  "Hook acting on mode instances (void return).")

;; Prompt buffer hooks
(define-hook-type prompt-buffer (function (prompt-buffer))
  "Hook acting on prompt buffer instances.")

(define-hook-type hook-prompt-buffer ()
  "Hook acting on prompt buffer instances (void return).")

;; Resource hooks
(define-hook-type resource (function (request-data) (or request-data null))
  "Hook acting on resource requests.
Returns modified request-data or NIL to block.")

(define-hook-type hook-resource ()
  "Hook acting on resource requests (void return).")
