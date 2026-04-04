;;;; history.lisp - History management for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; History entry class
;;; ============================================================================

(define-class history-entry ()
  ((url
    nil
    :type quri:uri
    :documentation "URL of the history entry.")
   (title
    ""
    :type string
    :documentation "Title of the page.")
   (timestamp
    (now)
    :type timestamp
    :documentation "Time when the entry was created.")
   (visit-count
    0
    :type integer
    :documentation "Number of times this URL has been visited.")
   (last-visit
    (now)
    :type timestamp
    :documentation "Time of the last visit."))
  (:export-class-name-p t)
  (:export-accessor-names-p t)
  (:documentation "A single entry in the global history."))

(defmethod print-object ((entry history-entry) stream)
  "Print history entry representation."
  (print-unreadable-object (entry stream :type t)
    (format stream "~a - ~a"
            (slot-value entry 'title)
            (quri:render-uri (slot-value entry 'url)))))

;;; ============================================================================
;;; Global history
;;; ============================================================================

(defvar *global-history* nil
  "List of all history entries.")

(defvar *history-file* nil
  "Path to the history file.")

;;; ============================================================================
;;; History initialization
;;; ============================================================================

(export-always 'initialize-history)
(defun initialize-history (&optional (file *history-file*))
  "Initialize history from FILE.
If FILE is NIL or doesn't exist, create an empty history."
  (setf *global-history* nil)
  (setf *history-file* file)
  (when (and file (file-exists-p file))
    (load-history-file file))
  *global-history*)

(export-always 'load-history-file)
(defun load-history-file (file)
  "Load history from FILE."
  (when (file-exists-p file)
    (let ((content (read-file-content file)))
      (when content
        (setf *global-history*
              (read-from-string content)))
      (format t "~&[HISTORY] Loaded ~a entries from ~a~%"
              (length *global-history*) file))))

(export-always 'save-history)
(defun save-history (&optional (file *history-file*))
  "Save history to FILE."
  (when file
    (let ((content (format nil "~s" *global-history*)))
      (write-file-content file content)
      (format t "~&[HISTORY] Saved ~a entries to ~a~%"
              (length *global-history*) file))))

;;; ============================================================================
;;; History operations
;;; ============================================================================

(export-always 'add-history-entry)
(defun add-history-entry (url title)
  "Add a new entry to the global history.
If URL already exists, update its visit count and last visit time."
  (let ((url (if (quri:uri-p url) url (quri:uri url))))
    (let ((existing (find-history-entry-by-url url)))
      (if existing
          ;; Update existing entry
          (progn
            (incf (slot-value existing 'visit-count))
            (setf (slot-value existing 'last-visit) (now)))
          ;; Create new entry
          (let ((entry (make-instance 'history-entry
                                      :url url
                                      :title title
                                      :visit-count 1
                                      :last-visit (now))))
            (push entry *global-history*))))))

(export-always 'find-history-entry-by-url)
(defun find-history-entry-by-url (url)
  "Find history entry by URL."
  (let ((url (if (quri:uri-p url) url (quri:uri url))))
    (find-if (lambda (entry)
               (string= (quri:render-uri (slot-value entry 'url))
                        (quri:render-uri url)))
             *global-history*)))

(export-always 'find-history-entry-by-title)
(defun find-history-entry-by-title (title)
  "Find history entry by TITLE (partial match)."
  (find-if (lambda (entry)
             (search title (slot-value entry 'title) :test #'char-equal))
           *global-history*))

(export-always 'search-history)
(defun search-history (query &optional (limit 50))
  "Search history by URL or title.
Returns up to LIMIT entries."
  (let ((results nil)
        (query-lower (string-downcase query)))
    (dolist (entry *global-history*)
      (when (or (search query-lower
                        (string-downcase (slot-value entry 'title))
                        :test #'char-equal)
                (search query-lower
                        (string-downcase (quri:render-uri (slot-value entry 'url)))
                        :test #'char-equal))
        (push entry results))
      (when (>= (length results) limit)
        (return)))
    (nreverse results)))

(export-always 'delete-history-entry)
(defun delete-history-entry (entry)
  "Delete ENTRY from history."
  (setf *global-history* (remove entry *global-history*)))

(export-always 'clear-history)
(defun clear-history ()
  "Clear all history."
  (setf *global-history* nil)
  (when *history-file*
    (delete-file-if-exists *history-file*)))

(export-always 'delete-history-by-url)
(defun delete-history-by-url (url)
  "Delete all history entries for URL."
  (let ((url (if (quri:uri-p url) url (quri:uri url))))
    (setf *global-history*
          (remove-if (lambda (entry)
                       (string= (quri:render-uri (slot-value entry 'url))
                                (quri:render-uri url)))
                     *global-history*))))

(export-always 'delete-history-by-date)
(defun delete-history-by-date (before-date)
  "Delete all history entries before BEFORE-DATE.
BEFORE-DATE should be a timestamp."
  (setf *global-history*
        (remove-if (lambda (entry)
                     (local-time:< (slot-value entry 'timestamp) before-date))
                   *global-history*)))

;;; ============================================================================
;;; History listing
;;; ============================================================================

(export-always 'list-history)
(defun list-history (&optional (limit 100))
  "Return a list of history entries, limited to LIMIT.
Entries are sorted by last visit time (most recent first)."
  (let ((sorted (sort (copy-list *global-history*)
                      (lambda (a b)
                        (local-time:> (slot-value a 'last-visit)
                                      (slot-value b 'last-visit))))))
    (subseq sorted 0 (min limit (length sorted)))))

(export-always 'list-history-by-date)
(defun list-history-by-date (start-date end-date &optional (limit 100))
  "Return history entries between START-DATE and END-DATE."
  (let ((results nil))
    (dolist (entry *global-history*)
      (let ((timestamp (slot-value entry 'timestamp)))
        (when (and (local-time:<= start-date timestamp)
                   (local-time:<= timestamp end-date))
          (push entry results))))
    (when limit
      (setf results (subseq results 0 (min limit (length results)))))
    (nreverse results)))

(export-always 'list-history-by-visit-count)
(defun list-history-by-visit-count (&optional (limit 100) (min-count 1))
  "Return history entries sorted by visit count.
Only includes entries with at least MIN-COUNT visits."
  (let ((filtered (remove-if (lambda (entry)
                               (< (slot-value entry 'visit-count) min-count))
                             *global-history*)))
    (let ((sorted (sort (copy-list filtered)
                        (lambda (a b)
                          (> (slot-value a 'visit-count)
                             (slot-value b 'visit-count))))))
      (subseq sorted 0 (min limit (length sorted))))))

;;; ============================================================================
;;; Buffer history (per-buffer navigation)
;;; ============================================================================

;; These functions are defined in buffer.lisp:
;; - add-history (method)
;; - history-backwards (method)
;; - history-forwards (method)

(export-always 'history-list)
(defun history-list (buffer)
  "Return the navigation history for BUFFER as a list."
  (let ((history (slot-value buffer 'history))
        (index (slot-value buffer 'history-index)))
    (loop for i from 0 below (fill-pointer history)
          collect (aref history i))))

(export-always 'history-current)
(defun history-current (buffer)
  "Return the current history entry for BUFFER."
  (let ((history (slot-value buffer 'history))
        (index (slot-value buffer 'history-index)))
    (when (>= index 0)
      (aref history index))))

(export-always 'history-position)
(defun history-position (buffer)
  "Return the current position in BUFFER's history."
  (slot-value buffer 'history-index))

(export-always 'history-length)
(defun history-length (buffer)
  "Return the length of BUFFER's history."
  (fill-pointer (slot-value buffer 'history)))

(export-always 'history-can-backward-p)
(defun history-can-backward-p (buffer)
  "Return T if BUFFER can navigate backwards."
  (> (slot-value buffer 'history-index) 0))

(export-always 'history-can-forward-p)
(defun history-can-forward-p (buffer)
  "Return T if BUFFER can navigate forwards."
  (let ((history (slot-value buffer 'history))
        (index (slot-value buffer 'history-index)))
    (< index (1- (fill-pointer history)))))

;;; ============================================================================
;;; History statistics
;;; ============================================================================

(export-always 'history-statistics)
(defun history-statistics ()
  "Return statistics about the global history."
  (let ((total (length *global-history*))
        (total-visits 0)
        (oldest nil)
        (newest nil))
    (dolist (entry *global-history*)
      (incf total-visits (slot-value entry 'visit-count))
      (let ((timestamp (slot-value entry 'timestamp)))
        (unless oldest
          (setf oldest timestamp))
        (unless newest
          (setf newest timestamp))
        (when (local-time:< timestamp oldest)
          (setf oldest timestamp))
        (when (local-time:> timestamp newest)
          (setf newest timestamp))))
    (list :total-entries total
          :total-visits total-visits
          :oldest-entry oldest
          :newest-entry newest
          :average-visits (if (> total 0)
                              (float (/ total-visits total))
                              0.0))))

(export-always 'history-top-sites)
(defun history-top-sites (&optional (limit 10))
  "Return the top LIMIT most visited sites."
  (list-history-by-visit-count limit 1))
