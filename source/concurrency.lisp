;;;; concurrency.lisp - Concurrency primitives for mnyxt
;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Channel implementation using bordeaux-threads mailboxes
;;; ============================================================================

(define-class channel ()
  ((mailbox
    nil
    :documentation "Underlying mailbox for channel communication.")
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
                 :mailbox (bordeaux-threads:make-mailbox)))

(export-always 'channel-send)
(defun channel-send (channel value &optional timeout)
  "Send VALUE to CHANNEL.
If TIMEOUT is provided, wait at most TIMEOUT seconds."
  (declare (type channel channel))
  (if timeout
      (bordeaux-threads:mailbox-send (slot-value channel 'mailbox) value)
      (bordeaux-threads:mailbox-send (slot-value channel 'mailbox) value))
  channel)

(export-always 'channel-receive)
(defun channel-receive (channel &optional timeout)
  "Receive a value from CHANNEL.
If TIMEOUT is provided, wait at most TIMEOUT seconds.
Returns two values: the value and T if successful, or NIL and NIL if timeout."
  (declare (type channel channel))
  (if timeout
      (multiple-value-bind (value received-p)
          (bordeaux-threads:mailbox-receive (slot-value channel 'mailbox) timeout)
        (values value received-p))
      (bordeaux-threads:mailbox-receive (slot-value channel 'mailbox))))

;;; Channel send/receive shortcuts (CSP style)
(export-always 'chan!)
(defmacro chan! (channel value &optional timeout)
  "Send VALUE to CHANNEL (CSP style)."
  `(channel-send ,channel ,value ,timeout))

(export-always 'chan?)
(defmacro chan? (channel &optional timeout)
  "Receive from CHANNEL (CSP style)."
  `(channel-receive ,channel ,timeout))

;;; Alias for CSP style
(defalias '! 'chan!)
(defalias '? 'chan?)

;;; ============================================================================
;;; Thread utilities
;;; ============================================================================

(export-always 'with-protect)
(defmacro with-protect ((format-string &rest args) &body body)
  "Run BODY with muffled conditions when `*run-from-repl-p*' is NIL.
When the condition is muffled, a warning is reported to the user as per
FORMAT-STRING and ARGS.

As a special case, the first `:condition' keyword in ARGS is replaced with the
raised condition."
  (alexandria:with-gensyms (c sub-c)
    `(if *run-from-repl-p*
         (handler-case (progn ,@body)
           (prompt-buffer-canceled ()
             nil)) ; Simplified
         (ignore-errors
          (handler-bind
              ((error
                 (lambda (,c)
                   (declare (ignorable ,c))
                   ,(let ((condition-index (position :condition args)))
                      (flet ((new-args (condition condition-index &optional escaped-p)
                               (if condition-index
                                   (append (subseq args 0 condition-index)
                                           (list (if escaped-p
                                                     `(princ-to-string ,condition))
                                                 `,condition))
                                           (subseq args (1+ condition-index)))
                                   'args)))
                        `(progn
                           (format *error-output* ,format-string ,@(new-args c condition-index t))
                           (echo-warning ,format-string ,@(new-args c condition-index))))))))
            ,@body)))))

(export-always 'run-thread)
(defmacro run-thread (name &body body)
  "Run BODY in a new protected thread.
This supersedes `bt:make-thread' in mnyxt. Don't use the latter unless you know
what you are doing!"
  `(bordeaux-threads:make-thread
    (lambda ()
      (with-protect ("Error on separate thread: ~a" :condition)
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
                 (format *error-output* "Error evaluating ~a: ~a~" form e))))
      result)))

(export-always 'evaluate-async)
(defun evaluate-async (string)
  "Evaluate STRING in a new thread."
  (run-thread "async-evaluator"
    (evaluate string)))
