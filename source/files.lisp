;;;; files.lisp - File utilities for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; File dialogs
;;; ============================================================================

(export-always 'file-dialog-open)
(defun file-dialog-open (&key
                         (title "Open File")
                         (default-directory nil)
                         (filters nil)
                         (multiple-p nil))
  "Show a file open dialog.

TITLE: Dialog title.
DEFAULT-DIRECTORY: Initial directory.
FILTERS: List of (description . pattern) cons cells.
MULTIPLE-P: Whether multiple files can be selected.

Returns: Pathname or list of pathnames, or NIL if cancelled."
  (declare (ignore title default-directory filters multiple-p))
  ;; Stub implementation - would use GTK file chooser in full implementation
  nil)

(export-always 'file-dialog-save)
(defun file-dialog-save (&key
                         (title "Save File")
                         (default-directory nil)
                         (default-filename nil)
                         (filters nil))
  "Show a file save dialog.

TITLE: Dialog title.
DEFAULT-DIRECTORY: Initial directory.
DEFAULT-FILENAME: Suggested filename.
FILTERS: List of (description . pattern) cons cells.

Returns: Pathname or NIL if cancelled."
  (declare (ignore title default-directory default-filename filters))
  ;; Stub implementation
  nil)

(export-always 'file-dialog-select-directory)
(defun file-dialog-select-directory (&key
                                     (title "Select Directory")
                                     (default-directory nil))
  "Show a directory selection dialog.

TITLE: Dialog title.
DEFAULT-DIRECTORY: Initial directory.

Returns: Pathname or NIL if cancelled."
  (declare (ignore title default-directory))
  ;; Stub implementation
  nil)

;;; ============================================================================
;;; Download management
;;; ============================================================================

(define-class download ()
  ((id
    nil
    :type integer
    :documentation "Unique identifier for the download.")
   (url
    nil
    :type quri:uri
    :documentation "URL being downloaded.")
   (destination
    nil
    :type pathname
    :documentation "Destination path for the download.")
   (status
    :pending
    :type (member :pending :downloading :paused :completed :failed :cancelled)
    :documentation "Current download status.")
   (progress
    0
    :type number
    :documentation "Download progress (0.0 to 1.0).")
   (total-size
    nil
    :type (or null integer)
    :documentation "Total size in bytes, or NIL if unknown.")
   (downloaded-size
    0
    :type integer
    :documentation "Bytes downloaded so far.")
   (start-time
    nil
    :type (or null timestamp)
    :documentation "Time when download started.")
   (end-time
    nil
    :type (or null timestamp)
    :documentation "Time when download completed.")
   (error
    nil
    :type (or null string)
    :documentation "Error message if failed."))
  (:export-class-name-p t)
  (:export-accessor-names-p t)
  (:documentation "A download operation."))

(defvar *download-list* nil
  "List of all downloads.")

(defvar *download-id-counter* 0
  "Counter for generating download IDs.")

(export-always 'make-download)
(defun make-download (url destination)
  "Create a new download for URL to DESTINATION."
  (let ((download (make-instance 'download
                                 :id (incf *download-id-counter*)
                                 :url (if (quri:uri-p url) url (quri:uri url))
                                 :destination destination
                                 :status :pending)))
    (push download *download-list*)
    download))

(export-always 'start-download)
(defun start-download (download)
  "Start DOWNLOAD."
  (setf (slot-value download 'status) :downloading)
  (setf (slot-value download 'start-time) (now))
  (ffi-download-start (slot-value download 'url)
                      (slot-value download 'destination))
  download)

(export-always 'cancel-download)
(defun cancel-download (download)
  "Cancel DOWNLOAD."
  (setf (slot-value download 'status) :cancelled)
  (ffi-download-cancel (slot-value download 'id))
  download)

(export-always 'pause-download)
(defun pause-download (download)
  "Pause DOWNLOAD."
  (setf (slot-value download 'status) :paused)
  (ffi-download-pause (slot-value download 'id))
  download)

(export-always 'resume-download)
(defun resume-download (download)
  "Resume DOWNLOAD."
  (setf (slot-value download 'status) :downloading)
  (ffi-download-resume (slot-value download 'id))
  download)

(export-always 'delete-download)
(defun delete-download (download)
  "Delete DOWNLOAD from the list."
  (setf *download-list* (remove download *download-list*)))

(export-always 'find-download)
(defun find-download (id)
  "Find download by ID."
  (find-if (lambda (d) (= (slot-value d 'id) id))
           *download-list*))

(export-always 'list-downloads)
(defun list-downloads (&key (status nil))
  "Return a list of downloads.
If STATUS is provided, filter by status."
  (if status
      (remove-if-not (lambda (d) (eq (slot-value d 'status) status))
                     *download-list*)
      *download-list*))

(export-always 'clear-completed-downloads)
(defun clear-completed-downloads ()
  "Remove all completed downloads from the list."
  (setf *download-list*
        (remove-if (lambda (d) (eq (slot-value d 'status) :completed))
                   *download-list*)))

;;; ============================================================================
;;; Bookmark management
;;; ============================================================================

(define-class bookmark ()
  ((url
    nil
    :type quri:uri
    :documentation "Bookmarked URL.")
   (title
    ""
    :type string
    :documentation "Bookmark title.")
   (created
    (now)
    :type timestamp
    :documentation "When the bookmark was created.")
   (tags
    nil
    :type (list-of string)
    :documentation "List of tags.")
   (folder
    nil
    :type (or null string)
    :documentation "Folder name for organization."))
  (:export-class-name-p t)
  (:export-accessor-names-p t)
  (:documentation "A bookmark."))

(defvar *bookmark-list* nil
  "List of all bookmarks.")

(defvar *bookmark-file* nil
  "Path to the bookmarks file.")

(export-always 'initialize-bookmarks)
(defun initialize-bookmarks (&optional (file *bookmarks-file*))
  "Initialize bookmarks from FILE."
  (setf *bookmark-list* nil)
  (setf *bookmark-file* file)
  (when (and file (file-exists-p file))
    (load-bookmark-file file))
  *bookmark-list*)

(export-always 'load-bookmark-file)
(defun load-bookmark-file (file)
  "Load bookmarks from FILE."
  (when (file-exists-p file)
    (let ((content (read-file-content file)))
      (when content
        (setf *bookmark-list* (read-from-string content)))
      (format t "~&[BOOKMARKS] Loaded ~a bookmarks from ~a~%"
              (length *bookmark-list*) file))))

(export-always 'save-bookmarks)
(defun save-bookmarks (&optional (file *bookmark-file*))
  "Save bookmarks to FILE."
  (when file
    (let ((content (format nil "~s" *bookmark-list*)))
      (write-file-content file content)
      (format t "~&[BOOKMARKS] Saved ~a bookmarks to ~a~%"
              (length *bookmark-list*) file))))

(export-always 'add-bookmark)
(defun add-bookmark (url title &key tags folder)
  "Add a bookmark for URL with TITLE.
TAGS is an optional list of tags.
FOLDER is an optional folder name."
  (let ((bookmark (make-instance 'bookmark
                                 :url (if (quri:uri-p url) url (quri:uri url))
                                 :title title
                                 :tags tags
                                 :folder folder)))
    (push bookmark *bookmark-list*)
    bookmark))

(export-always 'remove-bookmark)
(defun remove-bookmark (bookmark)
  "Remove BOOKMARK from the list."
  (setf *bookmark-list* (remove bookmark *bookmark-list*)))

(export-always 'find-bookmark)
(defun find-bookmark (url)
  "Find bookmark by URL."
  (let ((url (if (quri:uri-p url) url (quri:uri url))))
    (find-if (lambda (b)
               (string= (quri:render-uri (slot-value b 'url))
                        (quri:render-uri url)))
             *bookmark-list*)))

(export-always 'find-bookmarks-by-tag)
(defun find-bookmarks-by-tag (tag)
  "Find all bookmarks with TAG."
  (remove-if-not (lambda (b)
                   (member tag (slot-value b 'tags) :test #'string=))
                 *bookmark-list*))

(export-always 'find-bookmarks-by-folder)
(defun find-bookmarks-by-folder (folder)
  "Find all bookmarks in FOLDER."
  (remove-if-not (lambda (b)
                   (string= (slot-value b 'folder) folder))
                 *bookmark-list*))

(export-always 'list-bookmarks)
(defun list-bookmarks (&key tag folder)
  "Return a list of bookmarks.
If TAG is provided, filter by tag.
If FOLDER is provided, filter by folder."
  (let ((result *bookmark-list*))
    (when tag
      (setf result (find-bookmarks-by-tag tag)))
    (when folder
      (setf result (find-bookmarks-by-folder folder)))
    result))

(export-always 'add-bookmark-tag)
(defun add-bookmark-tag (bookmark tag)
  "Add TAG to BOOKMARK."
  (unless (member tag (slot-value bookmark 'tags) :test #'string=)
    (push tag (slot-value bookmark 'tags))))

(export-always 'remove-bookmark-tag)
(defun remove-bookmark-tag (bookmark tag)
  "Remove TAG from BOOKMARK."
  (setf (slot-value bookmark 'tags)
        (remove tag (slot-value bookmark 'tags) :test #'string=)))

(export-always 'move-bookmark-to-folder)
(defun move-bookmark-to-folder (bookmark folder)
  "Move BOOKMARK to FOLDER."
  (setf (slot-value bookmark 'folder) folder))

;;; ============================================================================
;;; Certificate management
;;; ============================================================================

(define-class certificate ()
  ((host
    nil
    :type string
    :documentation "Host this certificate is for.")
   (certificate-data
    nil
    :documentation "Certificate data.")
   (trusted-p
    nil
    :type boolean
    :documentation "Whether this certificate is trusted.")
   (expires
    nil
    :type (or null timestamp)
    :documentation "Certificate expiration date."))
  (:export-class-name-p t)
  (:export-accessor-names-p t)
  (:documentation "An SSL/TLS certificate."))

(defvar *certificate-store* (make-hash-table :test #'equal)
  "Store of known certificates.")

(export-always 'trust-certificate)
(defun trust-certificate (host certificate-data)
  "Trust CERTIFICATE for HOST."
  (let ((cert (make-instance 'certificate
                             :host host
                             :certificate-data certificate-data
                             :trusted-p t)))
    (setf (gethash host *certificate-store*) cert)
    cert))

(export-always 'untrust-certificate)
(defun untrust-certificate (host)
  "Remove trust for HOST's certificate."
  (remhash host *certificate-store*))

(export-always 'certificate-trusted-p)
(defun certificate-trusted-p (host)
  "Return T if HOST's certificate is trusted."
  (let ((cert (gethash host *certificate-store*)))
    (and cert (slot-value cert 'trusted-p))))

(export-always 'list-trusted-certificates)
(defun list-trusted-certificates ()
  "Return a list of all trusted certificates."
  (alexandria:hash-table-values
   (make-hash-table :test #'equal
                    :initial-contents
                    (loop for host being the hash-keys of *certificate-store*
                          using (hash-value cert)
                          when (slot-value cert 'trusted-p)
                            collect (cons host cert)))))

;;; ============================================================================
;;; Session management
;;; ============================================================================

(export-always 'save-session)
(defun save-session (&optional (file (merge-pathnames "session.lisp"
                                                      *user-data-dir*)))
  "Save current session (buffers, windows) to FILE."
  (let ((session-data
         (list :buffers (mapcar (lambda (b)
                                  (list :url (quri:render-uri (slot-value b 'url))
                                        :title (slot-value b 'title)))
                                (buffer-list))
               :windows (length (window-list))
               :time (now))))
    (write-file-content file (format nil "~s" session-data))
    (format t "~&[SESSION] Saved to ~a~%" file)))

(export-always 'restore-session)
(defun restore-session (&optional (file (merge-pathnames "session.lisp"
                                                         *user-data-dir*)))
  "Restore session from FILE.
Returns T if successful, NIL if no session file exists."
  (when (file-exists-p file)
    (let* ((content (read-file-content file))
           (data (read-from-string content)))
      (when data
        ;; Restore buffers
        (let ((buffers (getf data :buffers)))
          (when buffers
            (dolist (buf-data buffers)
              (make-buffer :url (getf buf-data :url) :load-url-p nil)))))
        (format t "~&[SESSION] Restored from ~a~%" file)
        t))))

(export-always 'clear-session)
(defun clear-session ()
  "Clear session data."
  (let ((file (merge-pathnames "session.lisp" *user-data-dir*)))
    (when (file-exists-p file)
      (delete-file file))))

;;; ============================================================================
;;; Export/import
;;; ============================================================================

(export-always 'export-bookmarks)
(defun export-bookmarks (file &key (format :netscape))
  "Export bookmarks to FILE in FORMAT.
FORMAT can be :netscape (HTML), :xbel (XML), or :json."
  (case format
    (:netscape
     (with-open-file (stream file :direction :output :if-exists :supersede)
       (format stream "<!DOCTYPE NETSCAPE-Bookmark-file-1>~%")
       (format stream "<META HTTP-EQUIV=\"Content-Type\" CONTENT=\"text/html; charset=UTF-8\">~%")
       (format stream "<TITLE>Bookmarks</TITLE>~%")
       (format stream "<H1>Bookmarks</H1>~%")
       (format stream "<DL><p>~%")
       (dolist (bookmark *bookmark-list*)
         (format stream "    <DT><A HREF=\"~a\">~a</A>~%"
                 (quri:render-uri (slot-value bookmark 'url))
                 (slot-value bookmark 'title)))
       (format stream "</DL><p>~%")))
    (:json
     (let ((json (format nil "{\"bookmarks\": [~{~a~^,~]}]"
                         (mapcar (lambda (b)
                                   (format nil
                                           "{\"url\":\"~a\",\"title\":\"~a\"}"
                                           (quri:render-uri (slot-value b 'url))
                                           (slot-value b 'title)))
                                 *bookmark-list*))))
       (write-file-content file json))))
  file)

(export-always 'import-bookmarks)
(defun import-bookmarks (file &key (format :netscape))
  "Import bookmarks from FILE in FORMAT.
Returns the number of bookmarks imported."
  (let ((count 0))
    (case format
      (:netscape
       (let ((content (read-file-content file)))
         (when content
           ;; Simple HTML bookmark parsing
           (loop for url-start = (search "<A HREF=\"" content)
                 while url-start
                 do
                 (let* ((url-end (search "\"" content :start2 (+ url-start 9)))
                        (url (subseq content (+ url-start 9) url-end))
                        (title-start (search ">" content :start2 url-end))
                        (title-end (search "<" content :start2 (1+ title-start)))
                        (title (subseq content (1+ title-start) title-end)))
                   (add-bookmark url title)
                   (incf count))
                 (setf content (subseq content (1+ url-start))))))))
    count))
