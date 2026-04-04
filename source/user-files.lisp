;;;; user-files.lisp - User file paths for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Directory paths
;;; ============================================================================

(defvar *user-data-dir*
  (merge-pathnames (or (uiop:os-environment "MNYXT_DATA_DIR")
                       "mnyxt/")
                   (or (uiop:xdg-data-home)
                       (user-homedir-pathname)))
  "Directory for user data files.")

(defvar *user-config-dir*
  (merge-pathnames (or (uiop:os-environment "MNYXT_CONFIG_DIR")
                       "mnyxt/")
                   (or (uiop:xdg-config-home)
                       (user-homedir-pathname)))
  "Directory for user configuration files.")

(defvar *user-cache-dir*
  (merge-pathnames (or (uiop:os-environment "MNYXT_CACHE_DIR")
                       "mnyxt/")
                   (or (uiop:xdg-cache-home)
                       (user-homedir-pathname)))
  "Directory for user cache files.")

;;; ============================================================================
;;; File paths
;;; ============================================================================

(defvar *config-file*
  (merge-pathnames "config.lisp" *user-config-dir*)
  "Path to the user configuration file.")

(defvar *auto-config-file*
  (merge-pathnames "auto-config.lisp" *user-config-dir*)
  "Path to the auto-configuration file.")

(defvar *history-file*
  (merge-pathnames "history.lisp" *user-data-dir*)
  "Path to the history file.")

(defvar *bookmarks-file*
  (merge-pathnames "bookmarks.lisp" *user-data-dir*)
  "Path to the bookmarks file.")

(defvar *downloads-file*
  (merge-pathnames "downloads.lisp" *user-data-dir*)
  "Path to the downloads file.")

;;; ============================================================================
;;; Directory creation
;;; ============================================================================

(export-always 'ensure-directories)
(defun ensure-directories ()
  "Ensure all user directories exist."
  (dolist (dir (list *user-data-dir*
                     *user-config-dir*
                     *user-cache-dir*))
    (ensure-directories-exist (merge-pathnames "dummy" dir))))

;;; ============================================================================
;;; File utilities
;;; ============================================================================

(export-always 'file-exists-p)
(defun file-exists-p (path)
  "Return T if PATH exists and is a regular file."
  (and path (probe-file path) (uiop:file-pathname-p path)))

(export-always 'directory-exists-p)
(defun directory-exists-p (path)
  "Return T if PATH exists and is a directory."
  (and path (probe-file path) (uiop:directory-pathname-p path)))

(export-always 'read-file-content)
(defun read-file-content (path)
  "Read and return the content of PATH as a string.
Returns NIL if the file doesn't exist."
  (when (file-exists-p path)
    (alexandria:read-file-into-string path)))

(export-always 'write-file-content)
(defun write-file-content (path content)
  "Write CONTENT to PATH, creating directories if needed."
  (ensure-directories-exist path)
  (alexandria:write-string-into-file content path :if-exists :supersede))

;;; ============================================================================
;;; Data file class
;;; ============================================================================

(define-class data-file ()
  ((base-path
    #p""
    :type pathname
    :documentation "Base path for the data file.")
   (name
    ""
    :type string
    :documentation "Name of the data file (without extension).")
   (content
    nil
    :documentation "Cached content of the file."))
  (:export-class-name-p t)
  (:export-accessor-names-p t)
  (:documentation "A data file that can be loaded from and saved to disk."))

(defmethod initialize-instance :after ((file data-file) &key)
  "Initialize the data file path."
  (when (string-empty-p (slot-value file 'name))
    (setf (slot-value file 'name)
          (pathname-name (slot-value file 'base-path)))))

(defmethod expand ((file data-file))
  "Expand FILE to its full path."
  (merge-pathnames (slot-value file 'base-path)
                   *user-data-dir*))

(defmethod content ((file data-file) &key (force-update nil))
  "Get the content of FILE.
If FORCE-UPDATE is T, reload from disk."
  (when (or force-update (null (slot-value file 'content)))
    (setf (slot-value file 'content)
          (read-file-content (expand file))))
  (slot-value file 'content))

(defmethod (setf content) (new-value (file data-file))
  "Set the content of FILE and save to disk."
  (setf (slot-value file 'content) new-value)
  (write-file-content (expand file) new-value)
  new-value)
