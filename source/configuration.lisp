;;;; configuration.lisp - Configuration system for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Configuration storage
;;; ============================================================================

(defvar *configuration* (make-hash-table :test 'equal)
  "Global configuration storage.")

(defvar *mode-configurations* (make-hash-table :test 'equal)
  "Configuration overrides for specific modes.")

;;; ============================================================================
;;; Define configuration macro
;;; ============================================================================

(export-always 'define-configuration)
(defmacro define-configuration (class-or-mode (&rest slot-settings) &body body)
  "Define configuration for CLASS-OR-MODE.

SLOT-SETTINGS is a list of (slot-name value) pairs.
BODY can contain additional configuration code.

Example:
  (define-configuration browser
    ((after-init-hook (hooks:add-hook %slot-value%
                        (lambda (b) (echo \"Browser initialized!\")))))
    ;; Additional configuration
    (setf *my-setting* t))"
  (let ((config-key (if (listp class-or-mode)
                        (first class-or-mode)
                        class-or-mode))
        (parent-mode (when (listp class-or-mode)
                       (second class-or-mode))))
    `(progn
       ;; Store slot settings
       ,@(loop for (slot value) in slot-settings
               collect `(setf (gethash ,(format nil "~a.~a" ',config-key slot)
                                       *configuration*)
                              ,value))
       ;; Store parent mode relationship
       ,@(when parent-mode
           `((setf (gethash ,(format nil "~a.parent" ',config-key)
                            *mode-configurations*)
                   ',parent-mode)))
       ;; Execute additional configuration body
       ,@body
       ;; Return configuration key for reference
       ',config-key)))

;;; ============================================================================
;;; Configuration access
;;; ============================================================================

(export-always 'slot-default)
(defun slot-default (slot-name class-or-mode)
  "Get the default value for SLOT-NAME of CLASS-OR-MODE.
The special variable %slot-value% can be used in configuration to refer to
the current slot value."
  (gethash (format nil "~a.~a" class-or-mode slot-name)
           *configuration*))

(export-always 'apply-configuration)
(defun apply-configuration (object class-symbol)
  "Apply configuration for CLASS-SYMBOL to OBJECT.
This processes all slot settings defined with `define-configuration'."
  (let ((prefix (format nil "~a." class-symbol)))
    (maphash (lambda (key value)
               (when (str:starts-with-p prefix key)
                 (let ((slot-name (intern (str:replace-first prefix "" key)
                                          (symbol-package class-symbol))))
                   ;; Handle %slot-value% placeholder
                   (let ((final-value
                          (if (and (listp value)
                                   (find '%slot-value% value))
                              (substitute (slot-value object slot-name)
                                          '%slot-value% value)
                              value)))
                     (when (slot-exists-p object slot-name)
                       (setf (slot-value object slot-name) final-value))))))
             *configuration*)))

;;; ============================================================================
;;; Configuration file handling
;;; ============================================================================

(defvar *config-file* nil
  "Path to the user configuration file.")

(defvar *auto-config-file* nil
  "Path to the auto-configuration file.")

(defvar *config-dir* nil
  "Directory for configuration files.")

(export-always 'load-config-file)
(defun load-config-file (path)
  "Load configuration from PATH.
Returns T if successful, NIL if file doesn't exist."
  (when (and path (probe-file path))
    (handler-case
        (progn
          (load path)
          (echo-info "Loaded configuration from ~a" path)
          t)
      (error (c)
        (echo-error "Failed to load configuration: ~a" c)
        nil))))

(export-always 'load-user-config)
(defun load-user-config ()
  "Load user configuration files.
First loads auto-config, then user config."
  (when *auto-config-file*
    (load-config-file *auto-config-file*))
  (when *config-file*
    (load-config-file *config-file*)))

;;; ============================================================================
;;; Theme configuration
;;; ============================================================================

(defvar *theme* nil
  "Current theme.")

(export-always 'define-theme)
(defmacro define-theme (name (&rest color-settings) &body body)
  "Define a theme with NAME and COLOR-SETTINGS.

COLOR-SETTINGS is a list of (color-name color-value) pairs.

Example:
  (define-theme +dark-theme+
    ((background-color \"#1a1a1a\")
     (on-background-color \"#ffffff\")
     (primary-color \"#007acc\")
     (on-primary-color \"#ffffff\")))"
  `(progn
     (defvar ,name (make-hash-table :test 'equal))
     ,@(loop for (color-name color-value) in color-settings
             collect `(setf (gethash ,(string-downcase color-name) ,name)
                            ,color-value))
     ',name))

;;; ============================================================================
;;; Default themes
;;; ============================================================================

(define-theme +default-theme+
  ((background-color "#ffffff")
   (on-background-color "#000000")
   (background-color- "#f0f0f0")
   (primary-color "#007acc")
   (primary-color+ "#005a9e")
   (on-primary-color "#ffffff")
   (secondary-color "#6c757d")
   (secondary-color+ "#5a6268")
   (on-secondary-color "#ffffff")
   (action-color "#28a745")
   (on-action-color "#ffffff")
   (warning-color "#ffc107")
   (on-warning-color "#000000")
   (error-color "#dc3545")
   (on-error-color "#ffffff")
   (success-color "#28a745")
   (on-success-color "#ffffff")
   (font-family "system-ui, -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif")
   (monospace-font-family "'SF Mono', Monaco, 'Cascadia Code', 'Roboto Mono', Consolas, monospace")))

(define-theme +dark-theme+
  ((background-color "#1a1a1a")
   (on-background-color "#ffffff")
   (background-color- "#2d2d2d")
   (primary-color "#007acc")
   (primary-color+ "#0098ff")
   (on-primary-color "#ffffff")
   (secondary-color "#6c757d")
   (secondary-color+ "#7a8288")
   (on-secondary-color "#ffffff")
   (action-color "#28a745")
   (on-action-color "#ffffff")
   (warning-color "#ffc107")
   (on-warning-color "#000000")
   (error-color "#dc3545")
   (on-error-color "#ffffff")
   (success-color "#28a745")
   (on-success-color "#ffffff")
   (font-family "system-ui, -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif")
   (monospace-font-family "'SF Mono', Monaco, 'Cascadia Code', 'Roboto Mono', Consolas, monospace")))
