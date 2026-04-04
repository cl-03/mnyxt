;;;; conditions.lisp - Condition classes for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Base condition
;;; ============================================================================

(define-condition mnyxt-condition (condition)
  ()
  (:documentation "Base condition for all mnyxt conditions."))

;;; ============================================================================
;;; Error conditions
;;; ============================================================================

(define-condition mnyxt-error (mnyxt-condition error)
  ()
  (:documentation "Base error condition for mnyxt."))

(define-condition buffer-error (mnyxt-error)
  ((buffer :initarg :buffer :reader buffer))
  (:documentation "Error related to a buffer."))

(define-condition window-error (mnyxt-error)
  ((window :initarg :window :reader window))
  (:documentation "Error related to a window."))

(define-command-canceled ()
  ()
  (:documentation "Condition signaled when a command is canceled."))

(define-condition prompt-buffer-canceled (mnyxt-error)
  ()
  (:documentation "Condition signaled when a prompt buffer is canceled."))

(define-condition configuration-error (mnyxt-error)
  ((file :initarg :file :reader configuration-file))
  (:documentation "Error loading configuration file."))

(define-command mode-error (mnyxt-error)
  ((mode :initarg :mode :reader mode))
  (:documentation "Error related to a mode."))

;;; ============================================================================
;;; Warning conditions
;;; ============================================================================

(define-condition mnyxt-warning (mnyxt-condition warning)
  ()
  (:documentation "Base warning condition for mnyxt."))

(define-condition deprecated-warning (mnyxt-warning)
  ((symbol :initarg :symbol :reader deprecated-symbol)
   (replacement :initarg :replacement :reader replacement-symbol))
  (:documentation "Warning about deprecated symbols."))

;;; ============================================================================
;;; Restart conditions
;;; ============================================================================

(define-condition restartable-error (mnyxt-error)
  ((restart-function :initarg :restart-function :reader restart-function))
  (:documentation "Error that can be restarted."))
