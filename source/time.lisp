;;;; time.lisp - Time utilities for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;; Dependency on local-time
(eval-when (:compile-toplevel :load-toplevel :execute)
  (ql:quickload '(:local-time) :silent t))

(import-from #:local-time)

;;; ============================================================================
;;; Timestamp class
;;; ============================================================================

(define-class timestamp ()
  ((unix-time
    0
    :type integer
    :documentation "Unix timestamp (seconds since epoch).")
   (timezone
    local-time:+utc+
    :type timezone
    :documentation "Timezone for display."))
  (:export-class-name-p t)
  (:export-accessor-names-p t)
  (:documentation "A timestamp with timezone support."))

;;; ============================================================================
;;; Time utilities
;;; ============================================================================

(export-always 'now)
(defun now ()
  "Return the current time as a timestamp."
  (local-time:now))

(export-always 'format-timestring)
(defun format-timestring (stream timestamp &key format)
  "Format TIMESTAMP to STREAM using FORMAT.
If FORMAT is NIL, use ISO 8601 format."
  (local-time:format-timestring stream timestamp :format format))

(export-always 'unix-to-timestamp)
(defun unix-to-timestamp (unix-time)
  "Convert UNIX-TIME (seconds since epoch) to a timestamp."
  (local-time:unix-to-timestamp unix-time))

(export-always 'timestamp-to-unix)
(defun timestamp-to-unix (timestamp)
  "Convert TIMESTAMP to Unix time (seconds since epoch)."
  (local-time:timestamp-to-unix timestamp))

(export-always 'timestamp<)
(defun timestamp< (ts1 ts2)
  "Return T if TS1 is before TS2."
  (local-time:timestamp< ts1 ts2))

(export-always 'timestamp>)
(defun timestamp> (ts1 ts2)
  "Return T if TS1 is after TS2."
  (local-time:timestamp> ts1 ts2))

(export-always 'timestamp=)
(defun timestamp= (ts1 ts2)
  "Return T if TS1 equals TS2."
  (local-time:timestamp= ts1 ts2))

;;; ============================================================================
;;; Time constants
;;; ============================================================================

(defconstant +seconds-per-minute+ 60)
(defconstant +seconds-per-hour+ (* 60 +seconds-per-minute+))
(defconstant +seconds-per-day+ (* 24 +seconds-per-hour+))
(defconstant +seconds-per-week+ (* 7 +seconds-per-day+))

;;; ============================================================================
;;; Relative time formatting
;;; ============================================================================

(export-always 'format-relative-time)
(defun format-relative-time (timestamp &key (time (now)))
  "Format TIMESTAMP relative to TIME.
Returns strings like 'just now', '5 minutes ago', '2 hours ago', etc."
  (let* ((diff (- (timestamp-to-unix time)
                  (timestamp-to-unix timestamp)))
         (abs-diff (abs diff))
         (future-p (< diff 0)))
    (cond
      ((< abs-diff +seconds-per-minute+)
       (if future-p "in a few seconds" "just now"))
      ((< abs-diff +seconds-per-hour+)
       (let ((mins (floor abs-diff +seconds-per-minute+)))
         (if future-p
             (format nil "in ~a minute~:p" mins)
             (format nil "~a minute~:p ago" mins))))
      ((< abs-diff +seconds-per-day+)
       (let ((hours (floor abs-diff +seconds-per-hour+)))
         (if future-p
             (format nil "in ~a hour~:p" hours)
             (format nil "~a hour~:p ago" hours))))
      ((< abs-diff +seconds-per-week+)
       (let ((days (floor abs-diff +seconds-per-day+)))
         (if future-p
             (format nil "in ~a day~:p" days)
             (format nil "~a day~:p ago" days))))
      (t
       (format-timestring nil timestamp)))))
