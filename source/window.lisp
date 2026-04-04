;;;; window.lisp - Window class for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Hook type definitions
;;; ============================================================================

(define-hook-type window-buffer (function (window buffer))
  "Hook acting on window and buffer.")

(define-hook-type window (function (window))
  "Hook acting on window instances.")

;;; ============================================================================
;;; Window class
;;; ============================================================================

(define-class window ()
  ((id
    0
    :type unsigned-byte
    :documentation "Unique identifier for a window.")
   (active-buffer
    nil
    :type (or null buffer)
    :documentation "The current buffer of the window.")
   (active-prompt-buffers
    nil
    :type (list-of prompt-buffer)
    :documentation "Stack of active prompt buffers.")
   (prompt-buffer-ready-channel
    nil
    :documentation "Channel for waiting on prompt buffer availability.")
   (fullscreen-p
    nil
    :type boolean
    :documentation "Whether the window is in fullscreen mode.")
   (maximized-p
    nil
    :type boolean
    :documentation "Whether the window is maximized.")
   (status-buffer
    nil
    :type (or null status-buffer)
    :documentation "The status buffer for this window.")
   (message-buffer
    nil
    :type (or null message-buffer)
    :documentation "The message buffer for this window.")
   (window-make-hook
    (make-instance 'hook-window)
    :type hook
    :documentation "Hook run after window creation.")
   (window-set-buffer-hook
    (make-instance 'hook-window-buffer)
    :type hook
    :documentation "Hook run before setting buffer.")
   (window-delete-hook
    (make-instance 'hook-window)
    :type hook
    :documentation "Hook run after window deletion."))
  (:export-class-name-p t)
  (:export-accessor-names-p t)
  (:metaclass standard-class)
  (:documentation "A window is a view where buffers are displayed."))

;;; ============================================================================
;;; Window ID generation
;;; ============================================================================

(defvar *window-id-counter* 0
  "Counter for generating unique window IDs.")

(defun new-window-id ()
  "Generate a new unique window ID."
  (incf *window-id-counter*))

;;; ============================================================================
;;; Window methods
;;; ============================================================================

(defmethod print-object ((window window) stream)
  "Print window representation."
  (print-unreadable-object (window stream :type t)
    (format stream "~a ~a"
            (slot-value window 'id)
            (let ((buffer (slot-value window 'active-buffer)))
              (if buffer
                  (format nil "~a" (title buffer))
                  "(no buffer)")))))

(defmethod initialize-instance :after ((window window) &key (browser *browser*))
  "Initialize window with unique ID and default values."
  (setf (slot-value window 'id) (new-window-id))
  (setf (slot-value window 'prompt-buffer-ready-channel) (make-channel))
  (setf (slot-value window 'status-buffer)
        (make-instance 'status-buffer :window window))
  (setf (slot-value window 'message-buffer)
        (make-instance 'message-buffer :window window))
  (when browser
    (setf (slot-value browser 'last-active-window) window)))

;;; ============================================================================
;;; Window list
;;; ============================================================================

(defvar *window-list* nil
  "List of all windows.")

(export-always 'window-list)
(defun window-list ()
  "Return the list of all windows."
  *window-list*)

(export-always 'current-window)
(defun current-window ()
  "Return the current window."
  (or *current-window* (first *window-list*)))

(export-always '(setf current-window))
(defun (setf current-window) (value)
  "Set the current window."
  (setq *current-window* value))

;;; ============================================================================
;;; Window creation and deletion
;;; ============================================================================

(export-always 'window-make)
(defun window-make (&optional (browser *browser*))
  "Create a new window in BROWSER."
  (let ((window (make-instance 'window :browser browser)))
    (push window *window-list*)
    (setf (current-window) window)
    (hooks:run-hook (slot-value window 'window-make-hook) window)
    window))

(export-always 'delete-window)
(defun delete-window (window)
  "Delete WINDOW."
  (hooks:run-hook (slot-value window 'window-delete-hook) window)
  (setf *window-list* (remove window *window-list*))
  (when (eq *current-window* window)
    (setf *current-window* (first *window-list*)))
  (ffi-window-delete window)
  window)

(export-always 'delete-current-window)
(defun delete-current-window (&optional (window (current-window)))
  "Delete the current window."
  (delete-window window))

;;; ============================================================================
;;; Buffer management for windows
;;; ============================================================================

(export-always 'ffi-window-set-buffer)
(defun ffi-window-set-buffer (window buffer &key (focus t))
  "Set WINDOW's active buffer to BUFFER.
If FOCUS is T, also focus the buffer."
  (hooks:run-hook (slot-value window 'window-set-buffer-hook) window buffer)
  (setf (slot-value window 'active-buffer) buffer)
  (when focus
    (setf (current-buffer) buffer))
  ;; Update window title
  (set-window-title window))

(export-always 'set-window-title)
(defun set-window-title (&optional (window (current-window)))
  "Update WINDOW's title based on active buffer."
  (let ((buffer (slot-value window 'active-buffer)))
    (when buffer
      ;; In a full implementation, this would call GTK to set the window title
      (format t "~&[WINDOW ~a] Title: ~a~%"
              (slot-value window 'id)
              (format nil "~a - mnyxt" (title buffer))))))

;;; ============================================================================
;;; Prompt buffer management
;;; ============================================================================

(export-always 'current-prompt-buffer)
(defun current-prompt-buffer (&optional (window (current-window)))
  "Return the current prompt buffer for WINDOW."
  (first (slot-value window 'active-prompt-buffers)))

(defun push-prompt-buffer (prompt-buffer &optional (window (current-window)))
  "Push PROMPT-BUFFER onto WINDOW's prompt buffer stack."
  (push prompt-buffer (slot-value window 'active-prompt-buffers))
  (calispel:! (slot-value window 'prompt-buffer-ready-channel) prompt-buffer))

(defun pop-prompt-buffer (&optional (window (current-window)))
  "Pop the current prompt buffer from WINDOW's stack."
  (let ((prompt-buffers (slot-value window 'active-prompt-buffers)))
    (when prompt-buffers
      (pop (slot-value window 'active-prompt-buffers))
      (calispel:? (slot-value window 'prompt-buffer-ready-channel) 0)
      ;; Show the next prompt buffer if any
      (when (slot-value window 'active-prompt-buffers)
        (show-prompt-buffer (first (slot-value window 'active-prompt-buffers)))))))

;;; ============================================================================
;;; Window state
;;; ============================================================================

(export-always 'toggle-fullscreen)
(defun toggle-fullscreen (&optional (window (current-window)))
  "Toggle fullscreen state of WINDOW."
  (setf (slot-value window 'fullscreen-p)
        (not (slot-value window 'fullscreen-p)))
  (if (slot-value window 'fullscreen-p)
      (ffi-window-fullscreen window)
      (ffi-window-unfullscreen window)))

(export-always 'toggle-maximize)
(defun toggle-maximize (&optional (window (current-window)))
  "Toggle maximized state of WINDOW."
  (setf (slot-value window 'maximized-p)
        (not (slot-value window 'maximized-p)))
  (if (slot-value window 'maximized-p)
      (ffi-window-maximize window)
      (ffi-window-unmaximize window)))

;;; ============================================================================
;;; FFI stubs (to be implemented by renderer)
;;; ============================================================================

(defun ffi-window-delete (window)
  "Delete WINDOW (FFI stub)."
  (format t "~&[FFI] Deleting window ~a~%" (slot-value window 'id)))

(defun ffi-window-fullscreen (window)
  "Set WINDOW to fullscreen (FFI stub)."
  (declare (ignore window))
  (format t "~&[FFI] Entering fullscreen~%"))

(defun ffi-window-unfullscreen (window)
  "Exit fullscreen for WINDOW (FFI stub)."
  (declare (ignore window))
  (format t "~&[FFI] Exiting fullscreen~%"))

(defun ffi-window-maximize (window)
  "Maximize WINDOW (FFI stub)."
  (declare (ignore window))
  (format t "~&[FFI] Maximizing window~%"))

(defun ffi-window-unmaximize (window)
  "Unmaximize WINDOW (FFI stub)."
  (declare (ignore window))
  (format t "~&[FFI] Unmaximizing window~%"))
