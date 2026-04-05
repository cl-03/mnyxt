;;;; conditions.lisp - Condition classes for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Base condition
;;; ============================================================================

(eval-when (:compile-toplevel :load-toplevel :execute)
  (define-condition mnyxt-condition (condition)
    ()
    (:documentation "Base condition for all mnyxt conditions."))

  (define-condition mnyxt-error (mnyxt-condition cl:error)
    ()
    (:report report-condition)
    (:documentation "Base error condition for mnyxt."))

  (define-condition buffer-error (mnyxt-error)
    ((buffer :initarg :buffer))
    (:report report-condition)
    (:documentation "Error related to a buffer."))

  (define-condition window-error (mnyxt-error)
    ((window :initarg :window))
    (:report report-condition)
    (:documentation "Error related to a window."))

  (define-condition command-canceled (mnyxt-error)
    ()
    (:documentation "Condition signaled when a command is canceled."))

  (define-condition prompt-buffer-canceled (mnyxt-error)
    ()
    (:documentation "Condition signaled when a prompt buffer is canceled."))

  (define-condition configuration-error (mnyxt-error)
    ((file :initarg :file))
    (:report report-condition)
    (:documentation "Error loading configuration file."))

  (define-condition mode-error (mnyxt-error)
    ((mode :initarg :mode))
    (:report report-condition)
    (:documentation "Error related to a mode."))

  (define-condition mnyxt-warning (mnyxt-condition cl:warning)
    ()
    (:documentation "Base warning condition for mnyxt."))

  (define-condition deprecated-warning (mnyxt-warning)
    ((symbol :initarg :symbol)
     (replacement :initarg :replacement))
    (:documentation "Warning about deprecated symbols."))

  (define-condition restartable-error (mnyxt-error)
    ((restart-function :initarg :restart-function))
    (:report report-condition)
    (:documentation "Error that can be restarted.")))

;;; ============================================================================
;;; Condition report function
;;; ============================================================================

(export-always 'report-condition)
(defun report-condition (condition stream)
  "Report condition to stream."
  (format stream "~a" condition))

;;; ============================================================================
;;; Condition accessors
;;; ============================================================================

(export-always 'buffer-error-buffer)
(defun buffer-error-buffer (condition)
  "Return the buffer from a buffer-error."
  (slot-value condition 'buffer))

(export-always 'window-error-window)
(defun window-error-window (condition)
  "Return the window from a window-error."
  (slot-value condition 'window))

(export-always 'configuration-file)
(defun configuration-file (condition)
  "Return the file from a configuration-error."
  (slot-value condition 'file))

(export-always 'mode-error-mode)
(defun mode-error-mode (condition)
  "Return the mode from a mode-error."
  (slot-value condition 'mode))

(export-always 'restart-function)
(defun restart-function (condition)
  "Return the restart function from a restartable-error."
  (slot-value condition 'restart-function))

(export-always 'deprecated-symbol)
(defun deprecated-symbol (condition)
  "Return the deprecated symbol from a deprecated-warning."
  (slot-value condition 'symbol))

(export-always 'replacement-symbol)
(defun replacement-symbol (condition)
  "Return the replacement symbol from a deprecated-warning."
  (slot-value condition 'replacement))
