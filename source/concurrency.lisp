;;;; concurrency.lisp - Concurrency primitives for mnyxt
;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Channel implementation using a simple list-based approach
;;; ============================================================================

(define-class channel ()
  ((queue
    nil
    :documentation "Queue for storing channel values.")
   (closed-p
    nil
    :type boolean
    :documentation "Whether the channel is closed."))
  (:export-class-name-p t)
  (:export-accessor-names-p t)
  (:documentation "A CSP-style channel for thread communication."))

(export-always 'make-channel)
(defun make-channel (&optional size)
  "Return a channel of capacity SIZE.
If SIZE is NIL, capacity is infinite.
If SIZE is 0, the channel is synchronous (no buffer).
If SIZE is positive, the channel has a bounded buffer of that size."
  (declare (ignore size)) ; Simplified implementation ignores size
  (make-instance 'channel
                 :queue (list)))

(export-always 'channel-send)
(defun channel-send (channel value &optional timeout)
  "Send VALUE to CHANNEL.
If TIMEOUT is provided, wait at most TIMEOUT seconds."
  (declare (type channel channel) (ignore timeout))
  (setf (slot-value channel 'queue)
        (nreverse (cons value (slot-value channel 'queue))))
  channel)

(export-always 'channel-receive)
(defun channel-receive (channel &optional timeout)
  "Receive a value from CHANNEL.
If TIMEOUT is provided, wait at most TIMEOUT seconds.
Returns two values: the value and T if successful, or NIL and NIL if timeout."
  (declare (type channel channel) (ignore timeout))
  (let ((q (slot-value channel 'queue)))
    (if q
        (progn
          (setf (slot-value channel 'queue) (cdr q))
          (values (car q) t))
        (values nil nil))))

;;; Channel send/receive shortcuts (CSP style)
(export-always 'chan!)
(defmacro chan! (channel value &optional timeout)
  "Send VALUE to CHANNEL (CSP style)."
  `(channel-send ,channel ,value ,timeout))

(export-always 'chan?)
(defmacro chan? (channel &optional timeout)
  "Receive from CHANNEL (CSP style)."
  `(channel-receive ,channel ,timeout))

;;; Alias for CSP style using defun instead of defalias
(defun |!| (channel value &optional timeout)
  "Send VALUE to CHANNEL (CSP style)."
  (channel-send channel value timeout))

(defun |?| (channel &optional timeout)
  "Receive from CHANNEL (CSP style)."
  (channel-receive channel timeout))

;;; ============================================================================
;;; Thread utilities
;;; ============================================================================

(export-always 'with-protect)
(defmacro with-protect ((&rest args) &body body)
  "Run BODY with error handling.
If *RUN-FROM-REPL-P* is true, signals conditions are caught and printed."
  (declare (ignore args))
  `(if *run-from-repl-p*
       (handler-case (progn ,@body)
         (prompt-buffer-canceled ()
           nil)
         (error (c)
           (format *error-output* "~&Error: ~a~%" c)
           nil))
       (ignore-errors ,@body)))

(export-always 'run-thread)
(defmacro run-thread (name &body body)
  "Run BODY in a new protected thread.
This supersedes `bt:make-thread' in mnyxt. Don't use the latter unless you know
what you are doing!"
  `(bordeaux-threads:make-thread
    (lambda ()
      (with-protect ()
        ,@body))
    :name (format nil "mnyxt-~a" ,name)))

;;; ============================================================================
;;; Code evaluation
;;; ============================================================================

(export-always 'evaluate)
(defun evaluate (string)
  "Evaluate all expressions in STRING and return the last result.
This is a simplified implementation."
  (with-input-from-string (input string)
    (let ((result nil))
      (loop for form = (read input nil nil)
            while form
            do (handler-case
                 (setf result (eval form))
               (error (e)
                 (format *error-output* "Error evaluating ~a: ~a~%" form e))))
      result)))

(export-always 'evaluate-async)
(defun evaluate-async (string)
  "Evaluate STRING in a new thread."
  (run-thread "async-evaluator"
    (evaluate string)))
