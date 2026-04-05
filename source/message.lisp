;;;; message.lisp - Message buffer for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Message types
;;; ============================================================================

(defconstant +message-info+ 'message-info
  "Information message type.")

(defconstant +message-warning+ 'message-warning
  "Warning message type.")

(defconstant +message-error+ 'message-error
  "Error message type.")

(defconstant +message-success+ 'message-success
  "Success message type.")

(defconstant +message-debug+ 'message-debug
  "Debug message type.")

;;; ============================================================================
;;; Message buffer class
;;; ============================================================================

(define-class message-buffer ()
  ((window
    nil
    :type (or null window)
    :documentation "The window this message buffer belongs to.")
   (current-message
    nil
    :type (or null string)
    :documentation "The current message being displayed.")
   (message-type
    nil
    :type (or null symbol)
    :documentation "The type of the current message.")
   (visible-p
    nil
    :type boolean
    :documentation "Whether the message buffer is visible.")
   (auto-hide-delay
    3000
    :type integer
    :documentation "Delay in milliseconds before auto-hiding messages.")
   (auto-hide-timer
    nil
    :type (or null timer)
    :documentation "Timer for auto-hiding messages.")
   (message-history
    (make-array 100 :fill-pointer 0 :adjustable t)
    :type vector
    :documentation "History of displayed messages."))
  (:export-class-name-p t)
  (:export-accessor-names-p t)
  (:documentation "The message buffer for displaying transient messages."))

;;; ============================================================================
;;; Message display
;;; ============================================================================

(export-always 'message)
(defun message (text &optional (type +message-info+) (window (current-window)))
  "Display TEXT as a message of TYPE in WINDOW.

TYPE can be:
- +message-info+ (default): Regular information message
- +message-warning+: Warning message
- +message-error+: Error message
- +message-success+: Success message
- +message-debug+: Debug message"
  (let ((message-buffer (slot-value window 'message-buffer)))
    (when message-buffer
      ;; Set current message
      (setf (slot-value message-buffer 'current-message) text)
      (setf (slot-value message-buffer 'message-type) type)
      (setf (slot-value message-buffer 'visible-p) t)
      ;; Add to history
      (vector-push-extend (list :text text :type type :time (now))
                          (slot-value message-buffer 'message-history))
      ;; Show the message
      (ffi-message-buffer-show message-buffer text type)
      ;; Schedule auto-hide for non-error messages
      (unless (eq type +message-error+)
        (schedule-auto-hide message-buffer))
      message-buffer)))

(export-always 'echo)
(defun echo (format-string &rest args)
  "Display a formatted message (alias for message).
Same as (message (apply #'format nil format-string args))."
  (message (apply #'format nil format-string args)))

(export-always 'echo-info)
(defun echo-info (format-string &rest args)
  "Display an info message."
  (message (apply #'format nil format-string args) +message-info+))

(export-always 'echo-warning)
(defun echo-warning (format-string &rest args)
  "Display a warning message."
  (message (apply #'format nil format-string args) +message-warning+))

(export-always 'echo-error)
(defun echo-error (format-string &rest args)
  "Display an error message."
  (message (apply #'format nil format-string args) +message-error+))

(export-always 'echo-success)
(defun echo-success (format-string &rest args)
  "Display a success message."
  (message (apply #'format nil format-string args) +message-success+))

(export-always 'echo-debug)
(defun echo-debug (format-string &rest args)
  "Display a debug message (only if *headless-p* is NIL)."
  (when (not *headless-p*)
    (message (apply #'format nil format-string args) +message-debug+)))

;;; ============================================================================
;;; Message buffer visibility
;;; ============================================================================

(export-always 'message-buffer-show)
(defun message-buffer-show (&optional (message-buffer (message-buffer-of-current-window)))
  "Show the message buffer."
  (when message-buffer
    (setf (slot-value message-buffer 'visible-p) t)
    (when (slot-value message-buffer 'current-message)
      (ffi-message-buffer-show message-buffer
                               (slot-value message-buffer 'current-message)
                               (slot-value message-buffer 'message-type)))))

(export-always 'message-buffer-hide)
(defun message-buffer-hide (&optional (message-buffer (message-buffer-of-current-window)))
  "Hide the message buffer."
  (when message-buffer
    (setf (slot-value message-buffer 'visible-p) nil)
    (ffi-message-buffer-hide message-buffer)))

(export-always 'message-buffer-clear)
(defun message-buffer-clear (&optional (message-buffer (message-buffer-of-current-window)))
  "Clear the current message."
  (when message-buffer
    (setf (slot-value message-buffer 'current-message) nil)
    (setf (slot-value message-buffer 'message-type) nil)
    (message-buffer-hide message-buffer)))

;;; ============================================================================
;;; Auto-hide functionality
;;; ============================================================================

(defun schedule-auto-hide (message-buffer)
  "Schedule auto-hide for MESSAGE-BUFFER after delay."
  (let ((delay (slot-value message-buffer 'auto-hide-delay)))
    ;; In a full implementation, this would use a timer
    ;; For now, just hide after delay using a simple thread
    (run-thread (format nil "message-auto-hide-~a" (get-universal-time))
      (sleep (/ delay 1000.0))
      (message-buffer-hide message-buffer))))

(export-always 'cancel-auto-hide)
(defun cancel-auto-hide (&optional (message-buffer (message-buffer-of-current-window)))
  "Cancel pending auto-hide for MESSAGE-BUFFER."
  (when message-buffer
    (let ((timer (slot-value message-buffer 'auto-hide-timer)))
      (when timer
        ;; Cancel the timer
        (setf (slot-value message-buffer 'auto-hide-timer) nil)))))

;;; ============================================================================
;;; Message history
;;; ============================================================================

(export-always 'message-history)
(defun message-history (&optional (message-buffer (message-buffer-of-current-window)))
  "Return the message history."
  (when message-buffer
    (let ((history (slot-value message-buffer 'message-history)))
      (coerce history 'list))))

(export-always 'clear-message-history)
(defun clear-message-history (&optional (message-buffer (message-buffer-of-current-window)))
  "Clear the message history."
  (when message-buffer
    (setf (slot-value message-buffer 'message-history)
          (make-array 100 :fill-pointer 0 :adjustable t))))

(export-always 'last-message)
(defun last-message (&optional (message-buffer (message-buffer-of-current-window)))
  "Return the last message."
  (when message-buffer
    (let ((history (slot-value message-buffer 'message-history)))
      (if (> (fill-pointer history) 0)
          (aref history (1- (fill-pointer history)))
          nil))))

;;; ============================================================================
;;; Helper functions
;;; ============================================================================

(defun message-buffer-of-current-window ()
  "Get the message buffer for the current window."
  (let ((window (current-window)))
    (when window
      (slot-value window 'message-buffer))))

;;; ============================================================================
;;; Message utilities
;;; ============================================================================

(export-always 'with-message)
(defmacro with-message ((text &optional (type '+message-info+)) &body body)
  "Execute BODY with TEXT displayed as a message.
The message is cleared after BODY completes."
  `(progn
     (message ,text ,type)
     (unwind-protect
          (progn ,@body)
       (message-buffer-clear))))

(export-always 'message-p)
(defun message-p (&optional (message-buffer (message-buffer-of-current-window)))
  "Return T if a message is currently displayed."
  (and message-buffer
       (slot-value message-buffer 'visible-p)
       (slot-value message-buffer 'current-message)))

(export-always 'current-message-text)
(defun current-message-text (&optional (message-buffer (message-buffer-of-current-window)))
  "Return the current message text."
  (when message-buffer
    (slot-value message-buffer 'current-message)))

(export-always 'current-message-type)
(defun current-message-type (&optional (message-buffer (message-buffer-of-current-window)))
  "Return the current message type."
  (when message-buffer
    (slot-value message-buffer 'message-type)))

;;; ============================================================================
;;; Message styles (for renderer)
;;; ============================================================================

(export-always 'message-style)
(defun message-style (type)
  "Return CSS style properties for message TYPE."
  (case type
    (+message-info+
      '(:background "#17a2b8" :foreground "#ffffff"))
    (+message-warning+
      '(:background "#ffc107" :foreground "#000000"))
    (+message-error+
      '(:background "#dc3545" :foreground "#ffffff"))
    (+message-success+
      '(:background "#28a745" :foreground "#ffffff"))
    (+message-debug+
      '(:background "#6c757d" :foreground "#ffffff"))
    (otherwise
      '(:background "#333333" :foreground "#ffffff"))))

(export-always 'message-icon)
(defun message-icon (type)
  "Return icon name for message TYPE."
  (case type
    (+message-info+ "information")
    (+message-warning+ "warning")
    (+message-error+ "error")
    (+message-success+ "checkmark")
    (+message-debug+ "bug")
    (otherwise "blank")))
