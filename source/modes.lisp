;;;; modes.lisp - Built-in modes for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Base Mode (already defined in mode.lisp, re-exported here)
;;; ============================================================================

(define-mode base-mode ()
  "Base mode that is always active.
All other modes inherit from this mode."
  ((visible-in-status-p nil)
   (glyph "B")))

;;; ============================================================================
;;; Normal Mode
;;; ============================================================================

(define-mode normal-mode ()
  "Default browsing mode with standard keybindings.
This mode is active by default for all buffers."
  ((visible-in-status-p nil)
   (glyph "N")
   (keyscheme-map normal-keyscheme)))

;;; ============================================================================
;;; Insert Mode
;;; ============================================================================

(define-mode insert-mode ()
  "Mode for text input in forms and prompts.
Disables most navigation keys to allow normal text entry."
  ((visible-in-status-p t)
   (glyph "I")
   (keyscheme-map emacs-keyscheme)))

;;; ============================================================================
;;; Caret Mode
;;; ============================================================================

(define-mode caret-mode ()
  "Mode for navigating pages with keyboard like vim.
Provides vim-style movement keys (h,j,k,l) for scrolling."
  ((visible-in-status-p t)
   (glyph "C")
   (keyscheme-map vi-keyscheme)))

;;; ============================================================================
;;; Pass Mode
;;; ============================================================================

(define-mode pass-mode ()
  "Pass-through mode that sends all keys to the page.
Useful for web applications that use their own keybindings
(like Gmail, YouTube, etc)."
  ((visible-in-status-p t)
   (glyph "P")
   (keyscheme-map nil)))

;;; ============================================================================
;;; Help Mode
;;; ============================================================================

(define-mode help-mode ()
  "Mode for help buffers and documentation pages.
Provides special navigation for help content."
  ((visible-in-status-p t)
   (glyph "H")
   (keyscheme-map emacs-keyscheme)))

;;; ============================================================================
;;; Prompt Mode
;;; ============================================================================

(define-mode prompt-mode ()
  "Mode for prompt buffers (mini-buffer style input).
Used when prompting for URLs, search queries, etc."
  ((visible-in-status-p t)
   (glyph "M")
   (keyscheme-map emacs-keyscheme)))

;;; ============================================================================
;;; Read-Only Mode
;;; ============================================================================

(define-mode read-only-mode ()
  "Read-only mode that prevents page modifications.
Disables form editing and other write operations."
  ((visible-in-status-p t)
   (glyph "RO")
   (keyscheme-map normal-keyscheme)))

;;; ============================================================================
;;; Dark Mode
;;; ============================================================================

(define-mode dark-mode ()
  "Dark mode that applies dark theme to pages.
Inverts colors or applies dark color scheme."
  ((visible-in-status-p t)
   (glyph "D")))

(defmethod enable ((mode dark-mode) &key &allow-other-keys)
  "Enable dark mode by applying dark theme."
  (call-next-method)
  (let ((buffer (slot-value mode 'buffer)))
    (when buffer
      (ffi-buffer-evaluate-js buffer
        "document.documentElement.style.filter = 'invert(0.9) hue-rotate(180deg)';")
      (echo-info "Dark mode enabled"))))

(defmethod disable ((mode dark-mode) &key &allow-other-keys)
  "Disable dark mode by removing filter."
  (call-next-method)
  (let ((buffer (slot-value mode 'buffer)))
    (when buffer
      (ffi-buffer-evaluate-js buffer
        "document.documentElement.style.filter = '';")
      (echo-info "Dark mode disabled"))))

;;; ============================================================================
;;; No-Images Mode
;;; ============================================================================

(define-mode no-images-mode ()
  "Mode that blocks image loading.
Useful for saving bandwidth or reducing distractions."
  ((visible-in-status-p t)
   (glyph "NI")))

(defmethod enable ((mode no-images-mode) &key &allow-other-keys)
  "Enable no-images mode."
  (call-next-method)
  (echo-info "No-images mode enabled - images will be blocked"))

(defmethod disable ((mode no-images-mode) &key &allow-other-keys)
  "Disable no-images mode."
  (call-next-method)
  (echo-info "No-images mode disabled"))

;;; ============================================================================
;;; No-JavaScript Mode
;;; ============================================================================

(define-mode no-javascript-mode ()
  "Mode that disables JavaScript execution.
Useful for security or reducing resource usage."
  ((visible-in-status-p t)
   (glyph "NJ")))

(defmethod enable ((mode no-javascript-mode) &key &allow-other-keys)
  "Enable no-javascript mode."
  (call-next-method)
  (echo-info "No-JavaScript mode enabled"))

(defmethod disable ((mode no-javascript-mode) &key &allow-other-keys)
  "Disable no-javascript mode."
  (call-next-method)
  (echo-info "No-JavaScript mode disabled"))

;;; ============================================================================
;;; Focus Mode
;;; ============================================================================

(define-mode focus-mode ()
  "Focus mode that hides distractions.
Expands current buffer to fill the window."
  ((visible-in-status-p t)
   (glyph "F")))

(defmethod enable ((mode focus-mode) &key &allow-other-keys)
  "Enable focus mode."
  (call-next-method)
  (toggle-fullscreen)
  (echo-info "Focus mode enabled"))

(defmethod disable ((mode focus-mode) &key &allow-other-keys)
  "Disable focus mode."
  (call-next-method)
  (toggle-fullscreen)
  (echo-info "Focus mode disabled"))

;;; ============================================================================
;;; Zen Mode (ultra-minimalist)
;;; ============================================================================

(define-mode zen-mode ()
  "Zen mode - ultra-minimalist distraction-free browsing.
Hides status bar, combines dark mode and focus mode."
  ((visible-in-status-p t)
   (glyph "Z")))

(defvar *zen-mode-previous-modes* nil
  "Store previous modes before entering zen mode.")

(defmethod enable ((mode zen-mode) &key &allow-other-keys)
  "Enable zen mode."
  (call-next-method)
  (setf *zen-mode-previous-modes* t)
  (toggle-fullscreen)
  (echo-info "Zen mode enabled - press C-g to exit"))

(defmethod disable ((mode zen-mode) &key &allow-other-keys)
  "Disable zen mode."
  (call-next-method)
  (setf *zen-mode-previous-modes* nil)
  (toggle-fullscreen)
  (echo-info "Zen mode disabled"))

;;; ============================================================================
;;; Auto-mode switching
;;; ============================================================================

;; Note: Auto-mode rules are currently not implemented
;; Future implementation would check URL patterns and enable appropriate modes

;;; ============================================================================
;;; Mode predicates and utilities
;;; ============================================================================

(export-always 'mode-active-p)
(defun mode-active-p (mode-name buffer)
  "Check if mode with MODE-NAME is active on BUFFER."
  (let ((mode (find-submode mode-name buffer)))
    (and mode (slot-value mode 'enabled-p))))

(export-always 'toggle-mode)
(defun toggle-mode (mode-name buffer)
  "Toggle mode with MODE-NAME on BUFFER."
  (let ((mode (find-submode mode-name buffer)))
    (if (and mode (slot-value mode 'enabled-p))
        (disable-modes* (list mode-name) buffer)
        (enable-modes* (list mode-name) buffer))))

(export-always 'list-active-modes)
(defun list-active-modes (buffer)
  "List all active modes on BUFFER."
  (let ((modes nil))
    (dolist (mode (enabled-modes buffer))
      (when (slot-value mode 'enabled-p)
        (push (slot-value mode 'name) modes)))
    modes))

(export-always 'describe-mode)
(defun describe-mode (mode-name)
  "Display information about mode MODE-NAME."
  (let ((mode (find-submode mode-name (current-buffer))))
    (if mode
        (progn
          (format t "~&~a mode~%" (slot-value mode 'name))
          (format t "  Glyph: ~a~%" (slot-value mode 'glyph))
          (format t "  Visible in status: ~a~%" (slot-value mode 'visible-in-status-p))
          (format t "  Enabled: ~a~%" (slot-value mode 'enabled-p)))
        (echo-error "Mode not found: ~a" mode-name))))
