;;;; browser.lisp - Browser class for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Hook type definitions
;;; ============================================================================

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *browser-hook-type* 'browser))

;;; ============================================================================
;;; Browser class
;;; ============================================================================

(defclass browser ()
  ((windows
    :initarg :windows
    :initform nil
    :accessor windows
    :type list
    :documentation "List of all windows.")
   (buffers
    :initarg :buffers
    :initform nil
    :accessor buffers
    :type list
    :documentation "List of all buffers.")
   (last-active-window
    :initarg :last-active-window
    :initform nil
    :accessor last-active-window
    :type (or null window)
    :documentation "The last active window.")
   (last-active-buffer
    :initarg :last-active-buffer
    :initform nil
    :accessor last-active-buffer
    :type (or null buffer)
    :documentation "The last active buffer.")
   (proxy-settings
    :initarg :proxy-settings
    :initform (make-hash-table)
    :accessor proxy-settings
    :type hash-table
    :documentation "Proxy configuration settings.")
   (resource-hooks
    :initarg :resource-hooks
    :initform (make-instance 'hook-resource)
    :accessor resource-hooks
    :type hook
    :documentation "Hooks for resource loading.")
   (browser-initialize-hook
    :initarg :browser-initialize-hook
    :initform (make-instance 'hook-browser)
    :accessor browser-initialize-hook
    :type hook
    :documentation "Hook run after browser initialization.")
   (browser-quit-hook
    :initarg :browser-quit-hook
    :initform (make-instance 'hook-browser)
    :accessor browser-quit-hook
    :type hook
    :documentation "Hook run before browser quits.")
   (make-window-hook
    :initarg :make-window-hook
    :initform (make-instance 'hook-browser)
    :accessor make-window-hook
    :type hook
    :documentation "Hook run when making a new window.")
   (delete-window-hook
    :initarg :delete-window-hook
    :initform (make-instance 'hook-browser)
    :accessor delete-window-hook
    :type hook
    :documentation "Hook run when deleting a window.")
   (make-buffer-hook
    :initarg :make-buffer-hook
    :initform (make-instance 'hook-browser)
    :accessor make-buffer-hook
    :type hook
    :documentation "Hook run when making a new buffer.")
   (delete-buffer-hook
    :initarg :delete-buffer-hook
    :initform (make-instance 'hook-browser)
    :accessor delete-buffer-hook
    :type hook
    :documentation "Hook run when deleting a buffer."))
  (:documentation "The browser object managing windows and buffers."))

;; Export class name
(eval-when (:compile-toplevel :load-toplevel :execute)
  (export 'browser))

;;; ============================================================================
;;; Global browser instance
;;; ============================================================================

(defvar *browser* nil
  "The current browser instance.")

(export-always '*browser*)
(export-always 'browser)

;;; ============================================================================
;;; Browser methods
;;; ============================================================================

(defmethod print-object ((browser browser) stream)
  "Print browser representation."
  (print-unreadable-object (browser stream :type t)
    (format stream "~a windows, ~a buffers"
            (length (slot-value browser 'windows))
            (length (slot-value browser 'buffers)))))

;;; ============================================================================
;;; Browser initialization
;;; ============================================================================

(export-always 'make-browser)
(defun make-browser (&key
                     (headless-p *headless-p*)
                     (profile-name "default"))
  "Create a new browser instance.

HEADLESS-P: If T, run without GUI.
PROFILE-NAME: Name of the profile to use."
  (declare (ignore headless-p profile-name))
  (let ((browser (make-instance 'browser)))
    ;; Set global browser instance
    (setf *browser* browser)
    ;; Initialize user directories
    (ensure-directories)
    ;; Load user configuration
    (load-user-config)
    ;; Run initialization hook
    (run-hook (slot-value browser 'browser-initialize-hook) browser)
    browser))

(export-always 'quit)
(defun quit (&optional (browser *browser*))
  "Quit the browser.
Run browser-quit-hook before exiting."
  (when browser
    ;; Run quit hook
    (run-hook (slot-value browser 'browser-quit-hook) browser)
    ;; Close all windows
    (dolist (window (slot-value browser 'windows))
      (delete-window window))
    ;; Clear global reference
    (setf *browser* nil))
  ;; Exit the application
  (uiop:quit))

;;; ============================================================================
;;; User configuration loading
;;; ============================================================================

;;; ============================================================================
;;; Window management
;;; ============================================================================

(export-always 'make-window)
(defun make-window (&key (browser *browser*) (buffer nil))
  "Create a new window in BROWSER.
If BUFFER is provided, use it as the initial buffer; otherwise create a new one."
  (let ((window (window-make browser)))
    ;; Create or use provided buffer
    (let ((buffer (or buffer (make-buffer :browser browser))))
      (ffi-window-set-buffer window buffer))
    ;; Run hook
    (run-hook (slot-value browser 'make-window-hook) browser window)
    window))

(export-always 'delete-window)
(defun delete-window (window &optional (browser *browser*))
  "Delete WINDOW from BROWSER."
  (when browser
    (run-hook (slot-value browser 'delete-window-hook) browser window))
  (setf *window-list* (remove window *window-list*))
  (when (eq *current-window* window)
    (setf *current-window* (first *window-list*)))
  (ffi-window-delete window)
  window)

;;; ============================================================================
;;; Buffer management
;;; ============================================================================

(export-always 'make-buffer)
(defun make-buffer (&key
                    (url "about:blank")
                    (browser *browser*)
                    (load-url-p t))
  "Create a new buffer in BROWSER.
If LOAD-URL-P is T, load the URL immediately."
  (let ((buffer (make-instance 'buffer :url (uri url))))
    ;; Add to browser's buffer list
    (push buffer (slot-value browser 'buffers))
    (push buffer *buffer-list*)
    ;; Initialize default modes
    (dolist (mode-symbol (slot-value buffer 'default-modes))
      (enable-mode mode-symbol buffer))
    ;; Load URL if requested
    (when load-url-p
      (load-url buffer url))
    ;; Run hook
    (run-hook (slot-value browser 'make-buffer-hook) browser buffer)
    buffer))

(export-always 'delete-buffer)
(defun delete-buffer (buffer &optional (browser *browser*))
  "Delete BUFFER from BROWSER."
  (when browser
    (run-hook (slot-value browser 'delete-buffer-hook) browser buffer))
  (setf *buffer-list* (remove buffer *buffer-list*))
  (when (eq *current-buffer* buffer)
    (setf *current-buffer* (first *buffer-list*)))
  buffer)

(export-always 'current-buffer)
(defun current-buffer (&optional (browser *browser*))
  "Return the current buffer."
  (declare (ignore browser))
  *current-buffer*)

;;; ============================================================================
;;; Buffer switching
;;; ============================================================================

(export-always 'switch-to-buffer)
(defun switch-to-buffer (buffer-or-name &optional (window (current-window)))
  "Switch WINDOW's buffer to BUFFER-OR-NAME.
BUFFER-OR-NAME can be a buffer instance, buffer name, or URL string."
  (let ((buffer (cond
                  ((buffer-p buffer-or-name) buffer-or-name)
                  ((stringp buffer-or-name)
                   (or (find-buffer-by-name buffer-or-name)
                       (make-buffer :url buffer-or-name)))
                  (t (error "Invalid buffer specifier: ~a" buffer-or-name)))))
    (ffi-window-set-buffer window buffer)
    buffer))

(export-always 'find-buffer-by-name)
(defun find-buffer-by-name (name &optional (browser *browser*))
  "Find buffer by NAME (title or URL)."
  (let ((buffers (if browser
                     (slot-value browser 'buffers)
                     *buffer-list*)))
    (find-if (lambda (buffer)
               (or (search name (title buffer) :test #'char-equal)
                   (search name (render-uri (url buffer)) :test #'char-equal)))
             buffers)))

(export-always 'find-buffer-by-id)
(defun find-buffer-by-id (id &optional (browser *browser*))
  "Find buffer by ID."
  (let ((buffers (if browser
                     (slot-value browser 'buffers)
                     *buffer-list*)))
    (find-if (lambda (buffer)
               (= (slot-value buffer 'id) id))
             buffers)))

;;; ============================================================================
;;; Buffer listing
;;; ============================================================================

(export-always 'list-buffers)
(defun list-buffers (&optional (browser *browser*))
  "Return a list of all buffers in BROWSER."
  (if browser
      (slot-value browser 'buffers)
      *buffer-list*))

(export-always 'list-windows)
(defun list-windows (&optional (browser *browser*))
  "Return a list of all windows in BROWSER."
  (if browser
      (slot-value browser 'windows)
      *window-list*))

;;; ============================================================================
;;; Proxy configuration
;;; ============================================================================

(export-always 'set-proxy)
(defun set-proxy (host port &optional (browser *browser*))
  "Set proxy settings for BROWSER."
  (when browser
    (setf (gethash "host" (slot-value browser 'proxy-settings)) host)
    (setf (gethash "port" (slot-value browser 'proxy-settings)) port)))

(export-always 'clear-proxy)
(defun clear-proxy (&optional (browser *browser*))
  "Clear proxy settings for BROWSER."
  (when browser
    (clrhash (slot-value browser 'proxy-settings))))

(export-always 'proxy-settings)
(defun proxy-settings (&optional (browser *browser*))
  "Return proxy settings for BROWSER."
  (when browser
    (let ((settings (slot-value browser 'proxy-settings)))
      (values (gethash "host" settings)
              (gethash "port" settings)))))

;;; ============================================================================
;;; Focus management
;;; ============================================================================

(export-always 'focus-window)
(defun focus-window (window &optional (browser *browser*))
  "Focus WINDOW and make it the current window."
  (setf (current-window) window)
  (when browser
    (setf (slot-value browser 'last-active-window) window))
  (let ((buffer (slot-value window 'active-buffer)))
    (when buffer
      (setf (current-buffer) buffer)
      (when browser
        (setf (slot-value browser 'last-active-buffer) buffer)))))

(export-always 'focus-buffer)
(defun focus-buffer (buffer &optional (window (current-window)))
  "Focus BUFFER in WINDOW."
  (ffi-window-set-buffer window buffer)
  (setf (current-buffer) buffer)
  (let ((browser *browser*))
    (when browser
      (setf (slot-value browser 'last-active-buffer) buffer))))

;;; ============================================================================
;;; Iteration utilities
;;; ============================================================================

(export-always 'do-buffers)
(defmacro do-buffers ((var &optional (browser '*browser*)) &body body)
  "Iterate over all buffers in BROWSER."
  `(dolist (,var (list-buffers ,browser))
     ,@body))

(export-always 'do-windows)
(defmacro do-windows ((var &optional (browser '*browser*)) &body body)
  "Iterate over all windows in BROWSER."
  `(dolist (,var (list-windows ,browser))
     ,@body))

(export-always 'map-buffers)
(defun map-buffers (fn &optional (browser *browser*))
  "Apply FN to all buffers in BROWSER."
  (mapcar fn (list-buffers browser)))

(export-always 'map-windows)
(defun map-windows (fn &optional (browser *browser*))
  "Apply FN to all windows in BROWSER."
  (mapcar fn (list-windows browser)))
