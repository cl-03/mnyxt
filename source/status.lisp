;;;; status.lisp - Status buffer for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Status buffer class
;;; ============================================================================

(defclass status-buffer ()
  ((window
    :initarg :window
    :initform nil
    :accessor window
    :type (or null window)
    :documentation "The window this status bar belongs to.")
   (left-status
    :initarg :left-status
    :initform ""
    :accessor left-status
    :type string
    :documentation "Left-aligned status text.")
   (center-status
    :initarg :center-status
    :initform ""
    :accessor center-status
    :type string
    :documentation "Center-aligned status text.")
   (right-status
    :initarg :right-status
    :initform ""
    :accessor right-status
    :type string
    :documentation "Right-aligned status text.")
   (visible-p
    :initarg :visible-p
    :initform t
    :accessor visible-p
    :type boolean
    :documentation "Whether the status bar is visible.")
   (update-hook
    :initarg :update-hook
    :initform (make-instance 'hook-buffer)
    :accessor update-hook
    :type hook
    :documentation "Hook run when status bar updates."))
  (:documentation "The status bar for displaying buffer/window state."))

;; Export class name
(eval-when (:compile-toplevel :load-toplevel :execute)
  (export 'status-buffer))

;;; ============================================================================
;;; Status buffer initialization
;;; ============================================================================

(defmethod initialize-instance :after ((status-buffer status-buffer) &key)
  "Initialize status buffer with default values."
  (setf (slot-value status-buffer 'left-status) "Ready")
  (setf (slot-value status-buffer 'center-status) "")
  (setf (slot-value status-buffer 'right-status) ""))

;;; ============================================================================
;;; Status bar display
;;; ============================================================================

(export-always 'status-buffer-show)
(defun status-buffer-show (&optional (status-buffer (status-buffer-of-current-window)))
  "Show the status bar."
  (when status-buffer
    (setf (slot-value status-buffer 'visible-p) t)
    (ffi-status-buffer-show status-buffer)))

(export-always 'status-buffer-hide)
(defun status-buffer-hide (&optional (status-buffer (status-buffer-of-current-window)))
  "Hide the status bar."
  (when status-buffer
    (setf (slot-value status-buffer 'visible-p) nil)
    (ffi-status-buffer-hide status-buffer)))

(export-always 'status-buffer-toggle)
(defun status-buffer-toggle (&optional (status-buffer (status-buffer-of-current-window)))
  "Toggle status bar visibility."
  (when status-buffer
    (if (slot-value status-buffer 'visible-p)
        (status-buffer-hide status-buffer)
        (status-buffer-show status-buffer))))

;;; ============================================================================
;;; Status bar updates
;;; ============================================================================

(export-always 'status-buffer-set-left)
(defun status-buffer-set-left (text &optional (status-buffer (status-buffer-of-current-window)))
  "Set the left status text."
  (when status-buffer
    (setf (slot-value status-buffer 'left-status) text)
    (status-buffer-update status-buffer)))

(export-always 'status-buffer-set-center)
(defun status-buffer-set-center (text &optional (status-buffer (status-buffer-of-current-window)))
  "Set the center status text."
  (when status-buffer
    (setf (slot-value status-buffer 'center-status) text)
    (status-buffer-update status-buffer)))

(export-always 'status-buffer-set-right)
(defun status-buffer-set-right (text &optional (status-buffer (status-buffer-of-current-window)))
  "Set the right status text."
  (when status-buffer
    (setf (slot-value status-buffer 'right-status) text)
    (status-buffer-update status-buffer)))

(export-always 'status-buffer-set-all)
(defun status-buffer-set-all (left center right
                              &optional (status-buffer (status-buffer-of-current-window)))
  "Set all status bar sections at once."
  (when status-buffer
    (setf (slot-value status-buffer 'left-status) left)
    (setf (slot-value status-buffer 'center-status) center)
    (setf (slot-value status-buffer 'right-status) right)
    (status-buffer-update status-buffer)))

(export-always 'status-buffer-clear)
(defun status-buffer-clear (&optional (status-buffer (status-buffer-of-current-window)))
  "Clear all status bar text."
  (when status-buffer
    (setf (slot-value status-buffer 'left-status) "")
    (setf (slot-value status-buffer 'center-status) "")
    (setf (slot-value status-buffer 'right-status) "")
    (status-buffer-update status-buffer)))

;;; ============================================================================
;;; Status buffer update
;;; ============================================================================

(export-always 'status-buffer-update)
(defun status-buffer-update (&optional (status-buffer (status-buffer-of-current-window)))
  "Update the status bar display."
  (when status-buffer
    ;; Run update hook
    (run-hook (slot-value status-buffer 'update-hook) status-buffer)
    ;; Update display
    (ffi-status-buffer-update status-buffer)))

;;; ============================================================================
;;; Status bar content generation
;;; ============================================================================

(export-always 'generate-status-line)
(defun generate-status-line (&optional (status-buffer (status-buffer-of-current-window)))
  "Generate the status line string from status buffer state."
  (if (not status-buffer)
      ""
      (let ((left (slot-value status-buffer 'left-status))
            (center (slot-value status-buffer 'center-status))
            (right (slot-value status-buffer 'right-status)))
        (format nil "~a | ~a | ~a" left center right))))

(export-always 'update-buffer-status)
(defun update-buffer-status (&optional (buffer (current-buffer)))
  "Update status bar based on current buffer state."
  (when buffer
    (let ((status-buffer (status-buffer-of-current-window)))
      (when status-buffer
        ;; Update left section with buffer info
        (setf (slot-value status-buffer 'left-status)
              (format nil "~a" (title buffer)))
        ;; Update center section with URL
        (setf (slot-value status-buffer 'center-status)
              (let ((url (render-uri (slot-value buffer 'url))))
                (if (> (length url) 50)
                    (format nil "...~a" (subseq url (max 0 (- (length url) 50))))
                    url)))
        ;; Update right section with loading/zoom info
        (let ((loading-p (slot-value buffer 'loading-p))
              (zoom (slot-value buffer 'zoom)))
          (setf (slot-value status-buffer 'right-status)
                (if loading-p
                    "Loading..."
                    (format nil "~a%" zoom))))
        (status-buffer-update status-buffer)))))

;;; ============================================================================
;;; Mode display in status bar
;;; ============================================================================

(export-always 'update-modes-status)
(defun update-modes-status (&optional (buffer (current-buffer)))
  "Update status bar with enabled modes."
  (when buffer
    (let* ((modes (enabled-modes buffer))
           (mode-string (format nil "~{~a~^, ~}"
                               (mapcar (lambda (mode)
                                         (or (slot-value mode 'glyph)
                                             (symbol-name (slot-value mode 'name))))
                                       modes))))
      (status-buffer-set-left
       (format nil "~a [~a]" (title buffer) mode-string)))))

;;; ============================================================================
;;; Helper functions
;;; ============================================================================

(defun status-buffer-of-current-window ()
  "Get the status buffer for the current window."
  (let ((window (current-window)))
    (when window
      (slot-value window 'status-buffer))))

;;; ============================================================================
;;; Progress indicator
;;; ============================================================================

(export-always 'show-progress)
(defun show-progress (percent &optional (status-buffer (status-buffer-of-current-window)))
  "Show progress percentage in status bar."
  (when status-buffer
    (setf (slot-value status-buffer 'right-status)
          (format nil "~a%" percent))
    (status-buffer-update status-buffer)))

(export-always 'show-loading)
(defun show-loading (&optional (status-buffer (status-buffer-of-current-window)))
  "Show loading indicator in status bar."
  (when status-buffer
    (setf (slot-value status-buffer 'right-status) "Loading...")
    (status-buffer-update status-buffer)))

(export-always 'hide-loading)
(defun hide-loading (&optional (status-buffer (status-buffer-of-current-window)))
  "Hide loading indicator."
  (when status-buffer
    (setf (slot-value status-buffer 'right-status) "")
    (status-buffer-update status-buffer)))
