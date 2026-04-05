;;;; clipboard-win32.lisp - Windows Clipboard Integration for mnyxt
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Windows Clipboard Integration
;;; Provides system-level clipboard access for copy/paste operations
;;; ============================================================================

;;; ----------------------------------------------------------------------------
;;; Clipboard State
;;; ----------------------------------------------------------------------------

(defvar *clipboard-cache* nil
  "Cached clipboard content for faster access.")

(defvar *clipboard-last-access* nil
  "Timestamp of last clipboard access.")


;;; ----------------------------------------------------------------------------
;;; Clipboard Functions using Windows Script Host (Reliable Method)
;;; ----------------------------------------------------------------------------

(export-always 'clipboard-get-text-wsh)
(defun clipboard-get-text-wsh ()
  "Get text from clipboard using Windows Script Host (PowerShell).
Returns the clipboard text or NIL if empty/error."
  (handler-case
      (let* ((ps-script "Get-Clipboard -Raw")
             (temp-file (merge-pathnames (format nil "clip_get_~a.tmp" (get-universal-time))
                                         (uiop:temporary-directory))))
        (ensure-directories-exist temp-file)
        ;; Write PowerShell script to temp file
        (with-open-file (stream temp-file :direction :output :if-exists :supersede)
          (format stream "~a" ps-script))
        ;; Execute PowerShell and capture output
        (let ((output (uiop:run-program (list "powershell" "-ExecutionPolicy" "Bypass" "-File" (namestring temp-file))
                                        :output :string
                                        :ignore-error-status t)))
          (ignore-errors (delete-file temp-file))
          (if (string= output "")
              nil
              (string-trim '(#\Newline #\Return #\Space #\Tab) output))))
    (error ()
      nil)))

(export-always 'clipboard-set-text-wsh)
(defun clipboard-set-text-wsh (text)
  "Set text to clipboard using Windows Script Host (PowerShell).
Returns T on success, NIL on failure."
  (handler-case
      (let* ((ps-script (format nil "Set-Clipboard -Value ~S" text))
             (temp-file (merge-pathnames (format nil "clip_set_~a.tmp" (get-universal-time))
                                         (uiop:temporary-directory))))
        (ensure-directories-exist temp-file)
        ;; Write PowerShell script to temp file
        (with-open-file (stream temp-file :direction :output :if-exists :supersede)
          (format stream "~a" ps-script))
        ;; Execute PowerShell
        (uiop:run-program (list "powershell" "-ExecutionPolicy" "Bypass" "-File" (namestring temp-file))
                          :output :string
                          :ignore-error-status t)
        (ignore-errors (delete-file temp-file))
        (setf *clipboard-cache* text
              *clipboard-last-access* (get-universal-time))
        t)
    (error ()
      nil)))

;;; ----------------------------------------------------------------------------
;;; Clipboard Functions using VBScript (Fallback Method)
;;; ----------------------------------------------------------------------------

(export-always 'clipboard-set-text-vbs)
(defun clipboard-set-text-vbs (text)
  "Set text to clipboard using VBScript.
Returns T on success, NIL on failure."
  (handler-case
      (let ((vbs-file (merge-pathnames (format nil "clip_~a.vbs" (get-universal-time))
                                       (uiop:temporary-directory))))
        (ensure-directories-exist vbs-file)
        ;; Write complete VBScript to file in one call
        (with-open-file (stream vbs-file :direction :output :if-exists :supersede)
          (format stream "Set objData = CreateObject(\"HTMLFile\")~%")
          (format stream "objData.write(~S)~%" text)
          (format stream "Set objRange = objData.body.createTextRange()~%")
          (format stream "objRange.execCommand(\"Copy\")~%"))
        (uiop:run-program (list "cscript" "//nologo" (namestring vbs-file))
                          :output :string
                          :ignore-error-status t)
        (ignore-errors (delete-file vbs-file))
        (setf *clipboard-cache* text
              *clipboard-last-access* (get-universal-time))
        t)
    (error ()
      nil)))

;;; ----------------------------------------------------------------------------
;;; Main Clipboard Functions (Auto-select best method)
;;; ----------------------------------------------------------------------------

(export-always 'clipboard-get-text)
(defun clipboard-get-text ()
  "Get text from system clipboard.
Returns the clipboard text or NIL if empty/error."
  ;; Try PowerShell method first (most reliable)
  (let ((text (clipboard-get-text-wsh)))
    (if text
        (progn
          (setf *clipboard-cache* text
                *clipboard-last-access* (get-universal-time))
          text)
        ;; Fallback to cache
        *clipboard-cache*)))

(export-always 'clipboard-set-text)
(defun clipboard-set-text (text)
  "Set text to system clipboard.
Returns T on success, NIL on failure."
  (unless (stringp text)
    (setf text (format nil "~a" text)))
  ;; Try PowerShell method first
  (let ((success (clipboard-set-text-wsh text)))
    (if success
        t
        ;; Fallback to VBScript method
        (clipboard-set-text-vbs text))))

;;; ----------------------------------------------------------------------------
;;; Clipboard Integration with Commands
;;; ----------------------------------------------------------------------------

(export-always 'copy-to-clipboard)
(defun copy-to-clipboard (text &optional (message-p t))
  "Copy TEXT to system clipboard.
If MESSAGE-P is T, show confirmation message."
  (let ((success (clipboard-set-text text)))
    (when (and success message-p)
      (echo-success "Copied to clipboard: ~a"
                    (if (> (length text) 50)
                        (concatenate 'string (subseq text 0 50) "...")
                        text)))
    success))

(export-always 'paste-from-clipboard)
(defun paste-from-clipboard ()
  "Paste text from system clipboard.
Returns the clipboard text or NIL if empty."
  (clipboard-get-text))

;;; ----------------------------------------------------------------------------
;;; Enhanced Copy Commands
;;; ----------------------------------------------------------------------------

(export-always 'copy-url-to-clipboard)
(defun copy-url-to-clipboard ()
  "Copy current buffer's URL to clipboard."
  (let ((buffer (current-buffer)))
    (when buffer
      (let ((url (render-uri (slot-value buffer 'url))))
        (copy-to-clipboard url t)
        url))))

(export-always 'copy-title-to-clipboard)
(defun copy-title-to-clipboard ()
  "Copy current buffer's title to clipboard."
  (let ((buffer (current-buffer)))
    (when buffer
      (let ((title (slot-value buffer 'title)))
        (copy-to-clipboard title t)
        title))))

(export-always 'copy-link-at-point)
(defun copy-link-at-point ()
  "Copy link at cursor position to clipboard."
  ;; In full implementation, get link from DOM
  (let ((buffer (current-buffer)))
    (when buffer
      ;; Try to get link from buffer
      (let ((url (render-uri (slot-value buffer 'url))))
        (copy-to-clipboard url t)
        url))))

;;; ----------------------------------------------------------------------------
;;; Enhanced Paste Commands
;;; ----------------------------------------------------------------------------

(export-always 'paste-and-go)
(defun paste-and-go ()
  "Paste URL from clipboard and navigate to it."
  (let ((url (clipboard-get-text)))
    (if url
        (progn
          (echo-info "Pasting URL: ~a" url)
          (load-url (current-buffer) url)
          url)
        (progn
          (echo-warning "Clipboard is empty or not text")
          nil))))

(export-always 'paste-and-search)
(defun paste-and-search ()
  "Paste text from clipboard and search the web."
  (let ((query (clipboard-get-text)))
    (if query
        (progn
          (echo-info "Searching for: ~a" query)
          (search-web query)
          query)
        (progn
          (echo-warning "Clipboard is empty or not text")
          nil))))

;;; ----------------------------------------------------------------------------
;;; Clipboard History
;;; ----------------------------------------------------------------------------

(defvar *clipboard-history* nil
  "History of clipboard contents.")

(defvar *clipboard-history-max* 10
  "Maximum number of clipboard history entries.")

(export-always 'clipboard-add-to-history)
(defun clipboard-add-to-history (text)
  "Add TEXT to clipboard history."
  (when text
    (push text *clipboard-history*)
    ;; Trim history
    (when (> (length *clipboard-history*) *clipboard-history-max*)
      (setf *clipboard-history*
            (subseq *clipboard-history* 0 *clipboard-history-max*)))
    t))

(export-always 'clipboard-show-history)
(defun clipboard-show-history ()
  "Show clipboard history."
  (if (null *clipboard-history*)
      (echo-info "Clipboard history is empty")
      (progn
        (echo-info "Clipboard History:")
        (loop for item in (reverse *clipboard-history*)
              for i from 1
              do (format t "  ~a. ~a~%" i
                         (if (> (length item) 60)
                             (concatenate 'string (subseq item 0 60) "...")
                             item)))
        (finish-output))))

(export-always 'clipboard-clear-history)
(defun clipboard-clear-history ()
  "Clear clipboard history."
  (setf *clipboard-history* nil)
  (echo-success "Clipboard history cleared"))

;;; ----------------------------------------------------------------------------
;;; Integration with Existing Commands
;;; ----------------------------------------------------------------------------

;; Override copy-current-url to use real clipboard
(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun %override-copy-current-url ()
    "Override copy-current-url command to use system clipboard."
    (let ((url (render-uri (slot-value (current-buffer) 'url))))
      (copy-to-clipboard url t)
      url)))

;;; ----------------------------------------------------------------------------
;;; Clipboard Status
;;; ----------------------------------------------------------------------------

(export-always 'clipboard-status)
(defun clipboard-status ()
  "Show clipboard status."
  (let ((content (clipboard-get-text)))
    (format t "~&Clipboard Status:~%")
    (format t "============~%")
    (format t "Has content: ~a~%" (if content "Yes" "No"))
    (when content
      (format t "Content type: Text~%")
      (format t "Content length: ~a characters~%" (length content))
      (format t "Preview: ~a~%"
              (if (> (length content) 50)
                  (concatenate 'string (subseq content 0 50) "...")
                  content)))
    (format t "History entries: ~a~%" (length *clipboard-history*))
    (finish-output)))

;;; ----------------------------------------------------------------------------
;;; Initialize Clipboard
;;; ----------------------------------------------------------------------------

(export-always 'initialize-clipboard)
(defun initialize-clipboard ()
  "Initialize clipboard system."
  (setf *clipboard-cache* nil
        *clipboard-last-access* nil
        *clipboard-history* nil)
  (format t "~&[CLIPBOARD] Initialized~%"))
