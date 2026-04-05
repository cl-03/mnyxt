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
    ((after-init-hook (add-hook %slot-value%
                        (lambda (b) (echo \"Browser initialized!\")))))
    ;; Additional configuration
    (setf *my-setting* t))"
  (let ((config-key (if (listp class-or-mode)
                        (first class-or-mode)
                        class-or-mode))
        (parent-mode (when (listp class-or-mode)
                       (second class-or-mode)))
        (forms nil))
    ;; Store slot settings
    (loop for (slot value) in slot-settings
          do (push `(setf (gethash ,(format nil "~a.~a" config-key slot) *configuration*) ,value)
                   forms))
    ;; Store parent mode relationship
    (when parent-mode
      (push `(setf (gethash ,(format nil "~a.parent" config-key) *mode-configurations*)
                   ,parent-mode)
            forms))
    ;; Add body forms
    (setq forms (nconc (reverse body) forms))
    ;; Return configuration key for reference
    (push `(quote ,config-key) forms)
    ;; Wrap in progn
    `(progn ,@forms)))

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

(define-theme +minimal-theme+
  ((background-color "#ffffff")
   (on-background-color "#333333")
   (background-color- "#f5f5f5")
   (primary-color "#333333")
   (primary-color+ "#000000")
   (on-primary-color "#ffffff")
   (secondary-color "#999999")
   (secondary-color+ "#777777")
   (on-secondary-color "#ffffff")
   (font-family "system-ui, sans-serif")
   (monospace-font-family "monospace")))

;;; ============================================================================
;;; Default configurations
;;; ============================================================================

(define-configuration browser
  ((default-zoom 1.0)
   (default-homepage "https://www.google.com")
   (enable-history t)
   (enable-cookies t)
   (enable-javascript t)
   (enable-images t)
   (auto-download-path "~/Downloads/")
   (search-engine "duckduckgo")))

(define-configuration buffer
  ((zoom 1.0)
   (auto-reload-interval nil)
   (default-font-size 16)
   (enable-caret-navigation nil)))

(define-configuration window
  ((default-width 1024)
   (default-height 768)
   (show-status-bar t)
   (show-mode-indicator t)))

;;; ============================================================================
;;; Configuration helpers
;;; ============================================================================

(export-always 'config)
(defun config (key &optional (default nil))
  "Get configuration value for KEY.
Returns DEFAULT if key is not found."
  (gethash key *configuration* default))

(export-always 'set-config)
(defun set-config (key value)
  "Set configuration value for KEY."
  (setf (gethash key *configuration*) value))

(export-always 'reset-config)
(defun reset-config (key)
  "Reset configuration value for KEY to default."
  (remhash key *configuration*))

(export-always 'list-config)
(defun list-config ()
  "List all configuration settings."
  (let ((configs nil))
    (maphash (lambda (key value)
               (push (cons key value) configs))
             *configuration*)
    configs))

(export-always 'describe-config)
(defun describe-config ()
  "Display all configuration settings."
  (format t "~&Current Configuration:~%")
  (format t "====================~%")
  (maphash (lambda (key value)
             (format t "  ~30a = ~a~%" key value))
           *configuration*)
  (finish-output))

;;; ============================================================================
;;; User configuration file utilities
;;; ============================================================================

(export-always 'locate-config-file)
(defun locate-config-file (&key (config-name "config.lisp"))
  "Locate or create user configuration file.
Returns the path to the config file."
  (let ((config-dir (or *config-dir*
                        (merge-pathnames "mnyxt/" (user-homedir-pathname)))))
    (ensure-directories-exist config-dir)
    (merge-pathnames config-name config-dir)))

(export-always 'ensure-config-file)
(defun ensure-config-file (&key (config-name "config.lisp"))
  "Ensure user configuration file exists, create if not.
Returns the path to the config file."
  (let ((config-file (locate-config-file :config-name config-name)))
    (unless (probe-file config-file)
      (with-open-file (stream config-file :direction :output :if-does-not-exist :create)
        (format stream ";;;; mnyxt user configuration file~%")
        (format stream ";;;; SPDX-License-Identifier: BSD-3-Clause~%~%")
        (format stream ";; Example configuration:~%")
        (format stream ";; (define-configuration browser~%")
        (format stream ";;   ((default-homepage \"https://www.google.com\")~%")
        (format stream ";;    (enable-javascript t)))~%"))
      (echo-info "Created default config file: ~a" config-file))
    config-file))

(export-always 'edit-config)
(defun edit-config ()
  "Open configuration file for editing."
  (let ((config-file (ensure-config-file)))
    (echo-info "Config file: ~a" config-file)
    ;; In full implementation: open in external editor
    (format t "~&Edit config file: ~a~%" config-file)
    config-file))

;;; ============================================================================
;;; Quick configuration presets
;;; ============================================================================

(export-always 'load-preset)
(defun load-preset (preset-name)
  "Load a configuration preset.
Available presets: minimal, dark, power-user"
  (case (intern (string-upcase preset-name))
    (MINIMAL
     (set-current-theme '+minimal-theme+)
     (echo-info "Loaded minimal preset"))
    (DARK
     (set-current-theme '+dark-theme+)
     (echo-info "Loaded dark preset"))
    (POWER-USER
     ;; Enable all advanced features
     (set-config 'enable-history t)
     (set-config 'enable-cookies t)
     (set-config 'enable-javascript t)
     (echo-info "Loaded power-user preset"))
    (otherwise
     (echo-error "Unknown preset: ~a" preset-name))))

(export-always 'list-presets)
(defun list-presets ()
  "List available configuration presets."
  (echo-info "Available presets: minimal, dark, power-user"))

;;; ============================================================================
;;; Current theme management
;;; ============================================================================

(defvar *current-theme* +default-theme+
  "Currently active theme.")

(export-always 'set-current-theme)
(defun set-current-theme (theme)
  "Set the current theme."
  (let ((resolved-theme (if (symbolp theme) (symbol-value theme) theme)))
    (setf *current-theme* resolved-theme)
    (echo-info "Theme set to ~a" (if (symbolp theme) theme "custom"))))
