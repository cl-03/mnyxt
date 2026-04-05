;;;; window.lisp - Window class for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Hook type definitions
;;; ============================================================================

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *window-buffer-hook-type* 'window-buffer)
  (defparameter *window-hook-type* 'window))

;;; ============================================================================
;;; Window class
;;; ============================================================================

(defclass window ()
  ((id
    :initarg :id
    :initform 0
    :accessor id
    :type unsigned-byte
    :documentation "Unique identifier for a window.")
   (active-buffer
    :initarg :active-buffer
    :initform nil
    :accessor active-buffer
    :type (or null buffer)
    :documentation "The current buffer of the window.")
   (active-prompt-buffers
    :initarg :active-prompt-buffers
    :initform nil
    :accessor active-prompt-buffers
    :type list
    :documentation "Stack of active prompt buffers.")
   (prompt-buffer-ready-channel
    :initarg :prompt-buffer-ready-channel
    :initform nil
    :accessor prompt-buffer-ready-channel
    :documentation "Channel for waiting on prompt buffer availability.")
   (fullscreen-p
    :initarg :fullscreen-p
    :initform nil
    :accessor fullscreen-p
    :type boolean
    :documentation "Whether the window is in fullscreen mode.")
   (maximized-p
    :initarg :maximized-p
    :initform nil
    :accessor maximized-p
    :type boolean
    :documentation "Whether the window is maximized.")
   (status-buffer
    :initarg :status-buffer
    :initform nil
    :accessor status-buffer
    :type (or null status-buffer)
    :documentation "The status buffer for this window.")
   (message-buffer
    :initarg :message-buffer
    :initform nil
    :accessor message-buffer
    :type (or null message-buffer)
    :documentation "The message buffer for this window.")
   (window-make-hook
    :initarg :window-make-hook
    :initform (make-instance 'hook-window)
    :accessor window-make-hook
    :type hook
    :documentation "Hook run after window creation.")
   (window-set-buffer-hook
    :initarg :window-set-buffer-hook
    :initform (make-instance 'hook-window-buffer)
    :accessor window-set-buffer-hook
    :type hook
    :documentation "Hook run before setting buffer.")
   (window-delete-hook
    :initarg :window-delete-hook
    :initform (make-instance 'hook-window)
    :accessor window-delete-hook
    :type hook
    :documentation "Hook run after window deletion."))
  (:documentation "A window is a view where buffers are displayed."))

;; Export class name
(eval-when (:compile-toplevel :load-toplevel :execute)
  (export 'window))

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

;;; ============================================================================
;;; Window creation and deletion
;;; ============================================================================

(export-always 'window-make)
(defun window-make (&optional (browser *browser*))
  "Create a new window in BROWSER."
  (let ((window (make-instance 'window :browser browser)))
    (push window *window-list*)
    (setf (current-window) window)
    (run-hook (slot-value window 'window-make-hook) window)
    window))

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
  (run-hook (slot-value window 'window-set-buffer-hook) window buffer)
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
  (chan! (slot-value window 'prompt-buffer-ready-channel) prompt-buffer))

(defun pop-prompt-buffer (&optional (window (current-window)))
  "Pop the current prompt buffer from WINDOW's stack."
  (let ((prompt-buffers (slot-value window 'active-prompt-buffers)))
    (when prompt-buffers
      (pop (slot-value window 'active-prompt-buffers))
      (chan? (slot-value window 'prompt-buffer-ready-channel) 0)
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
