;;;; download.lisp - Download Manager for mnyxt
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Download Manager
;;; Provides file download functionality with progress tracking
;;; ============================================================================

;;; ----------------------------------------------------------------------------
;;; Download Class
;;; ----------------------------------------------------------------------------

(defclass download ()
  ((id :initarg :id :initform 0 :accessor id :type unsigned-byte)
   (url :initarg :url :initform "" :accessor url :type string)
   (filename :initarg :filename :initform "" :accessor filename :type string)
   (suggested-filename :initarg :suggested-filename :initform "" :accessor suggested-filename :type string)
   (path :initarg :path :initform "" :accessor path :type string)
   (total-bytes :initarg :total-bytes :initform 0 :accessor total-bytes :type unsigned-byte)
   (received-bytes :initarg :received-bytes :initform 0 :accessor received-bytes :type unsigned-byte)
   (start-time :initarg :start-time :initform nil :accessor start-time)
   (end-time :initarg :end-time :initform nil :accessor end-time)
   (state :initarg :state :initform :waiting :accessor state :type (member :waiting :in-progress :paused :completed :cancelled :failed))
   (error-message :initarg :error-message :initform nil :accessor error-message :type (or string null))
   (buffer :initarg :buffer :initform nil :accessor buffer)
   (cancel-p :initarg :cancel-p :initform nil :accessor cancel-p :type boolean)
   (auto-open-p :initarg :auto-open-p :initform nil :accessor auto-open-p :type boolean))
  (:documentation "A file download."))

(defmethod print-object ((download download) stream)
  "Print download representation."
  (print-unreadable-object (download stream :type t)
    (format stream "~a [~a] ~a/~a bytes ~a"
            (slot-value download 'filename)
            (slot-value download 'state)
            (slot-value download 'received-bytes)
            (slot-value download 'total-bytes)
            (if (slot-value download 'total-bytes)
                (format nil "(~a%)" (round (* 100 (/ (slot-value download 'received-bytes)
                                                     (slot-value download 'total-bytes)))))
                ""))))

;;; ----------------------------------------------------------------------------
;;; Download Registry
;;; ----------------------------------------------------------------------------

(defvar *download-registry* (make-hash-table :test #'eq)
  "Registry of all downloads by ID.")

(defvar *download-id-counter* 0
  "Counter for generating unique download IDs.")

(defvar *download-list* nil
  "List of all downloads (newest first).")

(export-always 'register-download)
(defun register-download (download)
  "Register DOWNLOAD in the global registry."
  (let ((id (incf *download-id-counter*)))
    (setf (slot-value download 'id) id)
    (setf (gethash id *download-registry*) download)
    (push download *download-list*)
    download))

(export-always 'find-download)
(defun find-download (id)
  "Find download by ID."
  (gethash id *download-registry*))

(export-always 'delete-download)
(defun delete-download (id)
  "Delete download by ID."
  (let ((download (find-download id)))
    (when download
      (remhash id *download-registry*)
      (setf *download-list* (remove download *download-list*))
      t)))

(export-always 'list-downloads)
(defun list-downloads ()
  "Return a list of all downloads."
  *download-list*)

(export-always 'list-active-downloads)
(defun list-active-downloads ()
  "Return a list of active (in-progress or paused) downloads."
  (remove-if-not (lambda (d)
                   (member (slot-value d 'state) '(:in-progress :paused :waiting)))
                 *download-list*))

(export-always 'clear-completed-downloads)
(defun clear-completed-downloads ()
  "Clear completed and cancelled downloads from registry."
  (let ((to-remove nil))
    (maphash (lambda (id download)
               (declare (ignore id))
               (when (member (slot-value download 'state) '(:completed :cancelled))
                 (push download to-remove)))
             *download-registry*)
    (dolist (download to-remove)
      (delete-download (slot-value download 'id)))
    (length to-remove)))

;;; ----------------------------------------------------------------------------
;;; Download State
;;; ----------------------------------------------------------------------------

(defvar *default-download-path* nil
  "Default download directory. If NIL, prompts user for each download.")

(defvar *download-completed-hook* nil
  "Hook run when a download completes.")

(defvar *download-started-hook* nil
  "Hook run when a download starts.")

(defvar *download-failed-hook* nil
  "Hook run when a download fails.")

;; Initialize hooks at runtime
(defun initialize-download-hooks ()
  "Initialize download hooks."
  (setf *download-completed-hook* (make-instance 'hook)
        *download-started-hook* (make-instance 'hook)
        *download-failed-hook* (make-instance 'hook)))

;; Try to initialize hooks
(handler-case (initialize-download-hooks)
  (error () nil))

(defun run-hook-safe (hook-function download)
  "Safely run hook, creating it if needed."
  (let ((hook (or hook-function (make-instance 'hook))))
    (run-hook hook download)))

;;; ----------------------------------------------------------------------------
;;; Download Creation
;;; ----------------------------------------------------------------------------

(export-always 'make-download)
(defun make-download (url &key filename path buffer (auto-open-p nil))
  "Create a new download for URL."
  (let ((download (make-instance 'download
                                 :url (if (stringp url) url (render-uri url))
                                 :filename (or filename "")
                                 :suggested-filename (or filename "")
                                 :path (or path "")
                                 :buffer buffer
                                 :auto-open-p auto-open-p)))
    (register-download download)
    download))

;;; ----------------------------------------------------------------------------
;;; Download Control
;;; ----------------------------------------------------------------------------

(export-always 'start-download)
(defun start-download (download)
  "Start DOWNLOAD."
  (let ((state (slot-value download 'state)))
    (when (member state '(:waiting :paused :cancelled))
      (setf (slot-value download 'state) :in-progress)
      (setf (slot-value download 'start-time) (get-universal-time))
      (setf (slot-value download 'cancel-p) nil)
      (run-download-thread download)
      (run-hook-safe *download-started-hook* download)
      (echo-info "Download started: ~a" (slot-value download 'filename))
      t)))

(export-always 'pause-download)
(defun pause-download (download)
  "Pause DOWNLOAD."
  (when (eq (slot-value download 'state) :in-progress)
    (setf (slot-value download 'state) :paused)
    (echo-info "Download paused: ~a" (slot-value download 'filename))
    t))

(export-always 'resume-download)
(defun resume-download (download)
  "Resume paused DOWNLOAD."
  (when (eq (slot-value download 'state) :paused)
    (start-download download)
    t))

(export-always 'cancel-download)
(defun cancel-download (download)
  "Cancel DOWNLOAD."
  (let ((state (slot-value download 'state)))
    (when (member state '(:waiting :in-progress :paused))
      (setf (slot-value download 'cancel-p) t)
      (setf (slot-value download 'state) :cancelled)
      (setf (slot-value download 'end-time) (get-universal-time))
      (echo-warning "Download cancelled: ~a" (slot-value download 'filename))
      t)))

;;; ----------------------------------------------------------------------------
;;; Download Thread
;;; ----------------------------------------------------------------------------

(defun run-download-thread (download)
  "Run download in a background thread."
  (run-thread
   (lambda ()
     (handler-case
         (let* ((url (slot-value download 'url))
                (path (determine-download-path download))
                (buffer-size 8192)
                (total 0)
                (received 0))
           ;; In full implementation, this would use HTTP client
           ;; For now, simulate download progress
           (format t "~&[DOWNLOAD] Starting: ~a -> ~a~%" url path)
           (loop for i from 1 to 100
                 do (when (slot-value download 'cancel-p)
                      (return))
                 (setf received (* i buffer-size))
                 (setf total (* 100 buffer-size))
                 (setf (slot-value download 'received-bytes) received)
                 (setf (slot-value download 'total-bytes) total)
                 (sleep 0.1))
           ;; Complete download
           (unless (slot-value download 'cancel-p)
             (setf (slot-value download 'state) :completed)
             (setf (slot-value download 'end-time) (get-universal-time))
             (setf (slot-value download 'received-bytes) total)
             (run-hook-safe *download-completed-hook* download)
             (echo-success "Download completed: ~a" (slot-value download 'filename))))
       (error (e)
         (setf (slot-value download 'state) :failed)
         (setf (slot-value download 'error-message) (format nil "~a" e))
         (setf (slot-value download 'end-time) (get-universal-time))
         (run-hook-safe *download-failed-hook* download)
         (echo-error "Download failed: ~a - ~a" (slot-value download 'filename) e))))))

;;; ----------------------------------------------------------------------------
;;; Download Path Determination
;;; ----------------------------------------------------------------------------

(defun determine-download-path (download)
  "Determine the full path for DOWNLOAD."
  (let* ((default-path (or *default-download-path*
                           (namestring (merge-pathnames "Downloads/" (user-homedir-pathname)))))
         (filename (or (slot-value download 'filename)
                       (slot-value download 'suggested-filename)
                       (format nil "download_~a.tmp" (get-universal-time)))))
    (ensure-directories-exist default-path)
    (namestring (merge-pathnames filename default-path))))

(export-always 'set-default-download-path)
(defun set-default-download-path (path)
  "Set the default download path."
  (setf *default-download-path* (namestring path))
  (echo-info "Default download path set to: ~a" *default-download-path*))

;;; ----------------------------------------------------------------------------
;;; Download Commands
;;; ----------------------------------------------------------------------------

(export-always 'start-download-by-id)
(defun start-download-by-id (download-id)
  "Start download by ID."
  (let ((download (find-download (parse-integer download-id))))
    (if download
        (start-download download)
        (echo-error "Download not found: ~a" download-id))))

(export-always 'pause-download-by-id)
(defun pause-download-by-id (download-id)
  "Pause download by ID."
  (let ((download (find-download (parse-integer download-id))))
    (if download
        (pause-download download)
        (echo-error "Download not found: ~a" download-id))))

(export-always 'cancel-download-by-id)
(defun cancel-download-by-id (download-id)
  "Cancel download by ID."
  (let ((download (find-download (parse-integer download-id))))
    (if download
        (cancel-download download)
        (echo-error "Download not found: ~a" download-id))))

(export-always 'list-downloads-command)
(defun list-downloads-command ()
  "List all downloads."
  (format t "~&Downloads:~%")
  (format t "========~%")
  (if (null *download-list*)
      (echo-info "No downloads")
      (dolist (download (reverse *download-list*))
        (format t "  [~a] ~a~%  ~a ~a/~a bytes (~a%)~%"
                (slot-value download 'id)
                (slot-value download 'filename)
                (slot-value download 'state)
                (slot-value download 'received-bytes)
                (slot-value download 'total-bytes)
                (if (> (slot-value download 'total-bytes) 0)
                    (round (* 100 (/ (slot-value download 'received-bytes)
                                     (slot-value download 'total-bytes))))
                    0))))
  (finish-output))

(export-always 'clear-completed-downloads-command)
(defun clear-completed-downloads-command ()
  "Clear completed downloads."
  (let ((count (clear-completed-downloads)))
    (echo-success "Cleared ~a completed downloads" count)))

;;; ----------------------------------------------------------------------------
;;; Download Notifications
;;; ----------------------------------------------------------------------------

(export-always 'show-download-notification)
(defun show-download-notification (download)
  "Show notification for DOWNLOAD completion."
  (let ((filename (slot-value download 'filename))
        (path (slot-value download 'path)))
    (show-windows-message-enhanced
     (format nil "Download completed:~%~a~%~%Saved to:~%~a" filename path)
     "Download Complete"
     5)))

;;; ----------------------------------------------------------------------------
;;; Download Status Display
;;; ----------------------------------------------------------------------------

(export-always 'download-progress-string)
(defun download-progress-string (download)
  "Return progress string for DOWNLOAD."
  (let* ((received (slot-value download 'received-bytes))
         (total (slot-value download 'total-bytes))
         (state (slot-value download 'state)))
    (format nil "[~a] ~a: ~a/~a ~a"
            (ecase state
              (:waiting "WAIT")
              (:in-progress "DWN")
              (:paused "PAU")
              (:completed "OK")
              (:cancelled "CAN")
              (:failed "ERR"))
            (slot-value download 'filename)
            (format-size received)
            (if (> total 0) (format-size total) "???")
            (if (> total 0)
                (format nil "(~a%)" (round (* 100 (/ received total))))
                ""))))

(defun format-size (bytes)
  "Format BYTES as human-readable string."
  (cond
    ((< bytes 1024) (format nil "~a B" bytes))
    ((< bytes (* 1024 1024)) (format nil "~a KB" (round (/ bytes 1024))))
    ((< bytes (* 1024 1024 1024)) (format nil "~a MB" (round (/ bytes (* 1024 1024)))))
    (t (format nil "~a GB" (round (/ bytes (* 1024 1024 1024)))))))

;;; ----------------------------------------------------------------------------
;;; Download Status Summary
;;; ----------------------------------------------------------------------------

(export-always 'download-status)
(defun download-status ()
  "Show download manager status."
  (let* ((all (list-downloads))
         (active (list-active-downloads))
         (completed (count-if (lambda (d) (eq (slot-value d 'state) :completed)) all))
         (failed (count-if (lambda (d) (eq (slot-value d 'state) :failed)) all)))
    (format t "~&Download Manager Status:~%")
    (format t "====================~%")
    (format t "Total downloads: ~a~%" (length all))
    (format t "Active downloads: ~a~%" (length active))
    (format t "Completed: ~a~%" completed)
    (format t "Failed: ~a~%" failed)
    (when active
      (format t "~%Active Downloads:~%")
      (dolist (download active)
        (format t "  ~a~%" (download-progress-string download))))
    (finish-output)))

;;; ----------------------------------------------------------------------------
;;; Initialize Download Manager
;;; ----------------------------------------------------------------------------

(export-always 'initialize-download-manager)
(defun initialize-download-manager ()
  "Initialize download manager."
  (setf *download-registry* (make-hash-table :test #'eq)
        *download-id-counter* 0
        *download-list* nil
        *default-download-path* nil)
  (format t "~&[DOWNLOAD] Download manager initialized~%"))
