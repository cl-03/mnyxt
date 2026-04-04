;;;; concurrency.lisp - Concurrency primitives for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;; Dependencies
(eval-when (:compile-toplevel :load-toplevel :execute)
  (ql:quickload '(#:lparallel #:calispel #:bordeaux-threads) :silent t))

(import-from #:lparallel #:*kernel*)
(import-from #:calispel)
(import-from #:bordeaux-threads)

;;; ============================================================================
;;; Lparallel kernel initialization
;;; ============================================================================

(defun initialize-lparallel-kernel (&key (worker-count (serapeum:call-function 'bt:thread-count)))
  "Initialize the lparallel kernel with WORKER-COUNT.
If not supplied, set it to the number of CPU cores."
  (unless lparallel:*kernel*
    (setf lparallel:*kernel* (lparallel:make-kernel worker-count))))

(defun shutdown-lparallel-kernel ()
  "Shutdown the lparallel kernel."
  (when lparallel:*kernel*
    (lparallel:shutdown-kernel lparallel:*kernel*)
    (setf lparallel:*kernel* nil)))

;;; ============================================================================
;;; Channel utilities
;;; ============================================================================

(export-always 'make-channel)
(defun make-channel (&optional size)
  "Return a channel of capacity SIZE.
If SIZE is NIL, capacity is infinite.
If SIZE is 0, the channel is synchronous (no buffer).
If SIZE is positive, the channel has a bounded buffer of that size."
  (cond
    ((null size)
     (make-instance 'calispel:channel
                    :buffer (make-instance 'jpl-queues:unbounded-fifo-queue)))
    ((zerop size)
     (make-instance 'calispel:channel))
    ((plusp size)
     (make-instance 'calispel:channel
                    :buffer (make-instance 'jpl-queues:bounded-fifo-queue
                                           :capacity size)))))

(export-always 'drain-channel)
(defun drain-channel (channel &optional timeout)
  "Listen to CHANNEL until a value is available, then return all CHANNEL values
as a list.

TIMEOUT specifies how long to wait for a value after the first one.
This is a blocking operation."
  (labels ((fetch ()
             (multiple-value-bind (value received?)
                 (calispel:? channel timeout)
               (if received?
                   (cons value (fetch))
                   nil))))
    (cons (calispel:? channel)
          (nreverse (fetch)))))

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
             (log:debug "Prompt buffer interrupted")))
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
                           (log:error ,format-string ,@(new-args c condition-index))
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
  "Evaluate all expressions in STRING and return the last result as a list of values.
The list of values is useful when the last result is multi-valued.

You need not wrap multiple values in a PROGN; all top-level expressions are
evaluated in order."
  (let ((channel (make-channel 2)))
    (run-thread "evaluator"
      (let ((*standard-output* (make-string-output-stream)))
        (calispel:!
         channel
         (with-input-from-string (input string)
           (first
            (last
             (mapcar (lambda (s-exp)
                       (multiple-value-list
                        (with-protect ("Error in s-exp evaluation: ~a" :condition)
                          (eval s-exp))))
                     (alexandria:safe-slurp-stream-forms input))))))
        (calispel:! channel (get-output-stream-string *standard-output*))))
    (values (calispel:? channel) (calispel:? channel))))

(export-always 'evaluate-async)
(defun evaluate-async (string)
  "Like `evaluate' but does not block and does not return the result."
  (run-thread "async-evaluator"
    (with-input-from-string (input string)
      (dolist (s-exp (alexandria:safe-slurp-stream-forms input))
        (with-protect ("Error in s-exp evaluation: ~a" :condition)
          (eval s-exp))))))

;;; ============================================================================
;;; Parallel processing
;;; ============================================================================

(export-always 'pmapcar)
(defun pmapcar (function list)
  "Map FUNCTION over LIST in parallel using lparallel."
  (lparallel:pmapcar function list))

(export-always 'pmapcan)
(defun pmapcan (function list)
  "Mapcan FUNCTION over LIST in parallel using lparallel."
  (lparallel:pmapcan function list))

(export-always 'pmapcon)
(defun pmapcon (function list)
  "Mapcon FUNCTION over LIST in parallel using lparallel."
  (lparallel:pmapcon function list))
