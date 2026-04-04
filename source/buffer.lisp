;;;; buffer.lisp - Buffer class for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Hook type definitions
;;; ============================================================================

(define-hook-type keymaps-buffer
    (function ((list-of keymaps:keymap) buffer)
              (values &optional (list-of keymaps:keymap) buffer))
  "Hook to modify keymaps.")

(define-hook-type url->url (function (quri:uri) quri:uri)
  "Hook getting a URI and returning same/another one.")

;;; ============================================================================
;;; Buffer class
;;; ============================================================================

(define-class buffer ()
  ((id
    0
    :type unsigned-byte
    :documentation "Unique identifier for a buffer.")
   (url
    (quri:uri "")
    :type quri:uri
    :documentation "Current URL of the buffer.")
   (title
    ""
    :type string
    :documentation "Title of the buffer.")
   (loading-p
    nil
    :type boolean
    :documentation "Whether the buffer is currently loading.")
   (last-access
    (now)
    :type timestamp
    :documentation "Timestamp when the buffer was last accessed.")
   (zoom
    100
    :type integer
    :documentation "Zoom level as a percentage.")
   (history
    (make-array 100 :fill-pointer 0 :adjustable t)
    :type vector
    :documentation "Navigation history.")
   (history-index
    -1
    :type integer
    :documentation "Current position in history.")
   (modes
    nil
    :type (list-of mode)
    :documentation "List of mode instances.")
   (default-modes
    '(base-mode)
    :type (list-of symbol)
    :documentation "Default modes to instantiate on buffer creation.")
   (buffer-delete-hook
    (make-instance 'hook-buffer)
    :type hook
    :documentation "Hook run before buffer deletion."))
  (:export-class-name-p t)
  (:export-accessor-names-p t)
  (:metaclass standard-class)
  (:documentation "A buffer is the fundamental unit of displayed content.
Buffers result from the computations of a web renderer, which generates a visual
representation of HTML documents."))

;;; ============================================================================
;;; Buffer ID generation
;;; ============================================================================

(defvar *buffer-id-counter* 0
  "Counter for generating unique buffer IDs.")

(defun new-buffer-id ()
  "Generate a new unique buffer ID."
  (incf *buffer-id-counter*))

;;; ============================================================================
;;; Buffer methods
;;; ============================================================================

(defmethod print-object ((buffer buffer) stream)
  "Print buffer representation."
  (print-unreadable-object (buffer stream :type t)
    (format stream "~a ~a" (slot-value buffer 'id)
            (or (and (not (string-empty-p (slot-value buffer 'title)))
                     (slot-value buffer 'title))
                "(no title)"))))

(defmethod initialize-instance :after ((buffer buffer) &key)
  "Initialize buffer with unique ID."
  (setf (slot-value buffer 'id) (new-buffer-id)))

(defmethod (setf url) :after (new-url (buffer buffer))
  "Update last-access when URL changes."
  (setf (slot-value buffer 'last-access) (now)))

;;; ============================================================================
;;; Buffer history
;;; ============================================================================

(defmethod add-history ((buffer buffer) url title)
  "Add URL to buffer's history."
  (let* ((history (slot-value buffer 'history))
         (index (slot-value buffer 'history-index)))
    ;; Remove forward history if we're not at the end
    (when (< index (1- (fill-pointer history)))
      (setf (fill-pointer history) (1+ index)))
    ;; Add new entry
    (vector-push-extend (list :url url :title title :time (now)) history)
    (setf (slot-value buffer 'history-index) (1- (fill-pointer history)))))

(defmethod history-backwards ((buffer buffer))
  "Navigate backwards in history."
  (let* ((index (slot-value buffer 'history-index)))
    (when (> index 0)
      (decf (slot-value buffer 'history-index))
      (let ((entry (aref (slot-value buffer 'history)
                         (slot-value buffer 'history-index))))
        (when entry
          (load-url buffer (getf entry :url)))))))

(defmethod history-forwards ((buffer buffer))
  "Navigate forwards in history."
  (let* ((history (slot-value buffer 'history))
         (index (slot-value buffer 'history-index)))
    (when (< index (1- (fill-pointer history)))
      (incf (slot-value buffer 'history-index))
      (let ((entry (aref history (slot-value buffer 'history-index))))
        (when entry
          (load-url buffer (getf entry :url)))))))

;;; ============================================================================
;;; Mode management for buffers
;;; ============================================================================

(defmethod modes :after ((buffer buffer))
  "Return modes for this buffer."
  (slot-value buffer 'modes))

(defmethod (setf modes) :after (new-modes (buffer buffer))
  "Update modes for this buffer."
  (setf (slot-value buffer 'modes) new-modes))

(defmethod enable-mode ((mode-symbol symbol) buffer)
  "Enable mode specified by MODE-SYMBOL on BUFFER."
  (let ((mode (make-instance mode-symbol :buffer buffer)))
    (enable mode)
    (pushnew mode (slot-value buffer 'modes) :test #'eq)))

(defmethod disable-mode ((mode-symbol symbol) buffer)
  "Disable mode specified by MODE-SYMBOL on BUFFER."
  (let ((mode (find-if (lambda (m)
                         (eq (class-name (class-of m)) mode-symbol))
                       (slot-value buffer 'modes))))
    (when mode
      (disable mode)
      (setf (slot-value buffer 'modes)
            (remove mode (slot-value buffer 'modes))))))

;;; ============================================================================
;;; Buffer list
;;; ============================================================================

(defvar *buffer-list* nil
  "List of all buffers.")

(export-always 'buffer-list)
(defun buffer-list ()
  "Return the list of all buffers."
  *buffer-list*)

(export-always 'current-buffer)
(defun current-buffer ()
  "Return the current buffer."
  (or *current-buffer* (first *buffer-list*)))

(export-always '(setf current-buffer))
(defun (setf current-buffer) (value)
  "Set the current buffer."
  (setq *current-buffer* value))

;;; ============================================================================
;;; Buffer creation and deletion
;;; ============================================================================

(export-always 'make-buffer)
(defun make-buffer (&key (url "about:blank") (load-url-p t))
  "Create a new buffer.
If LOAD-URL-P is T, load the URL immediately."
  (let ((buffer (make-instance 'buffer :url (quri:uri url))))
    (push buffer *buffer-list*)
    (setf (current-buffer) buffer)
    ;; Initialize default modes
    (dolist (mode-symbol (slot-value buffer 'default-modes))
      (enable-mode mode-symbol buffer))
    ;; Load URL if requested
    (when load-url-p
      (load-url buffer url))
    buffer))

(export-always 'delete-buffer)
(defun delete-buffer (buffer)
  "Delete BUFFER."
  (hooks:run-hook (slot-value buffer 'buffer-delete-hook) buffer)
  (setf *buffer-list* (remove buffer *buffer-list*))
  (when (eq *current-buffer* buffer)
    (setf *current-buffer* (first *buffer-list*)))
  buffer)

;;; ============================================================================
;;; URL loading
;;; ============================================================================

(export-always 'load-url)
(defun load-url (buffer url)
  "Load URL in BUFFER."
  (let ((url (if (quri:uri-p url) url (quri:uri url))))
    (setf (slot-value buffer 'url) url)
    (setf (slot-value buffer 'loading-p) t)
    (setf (slot-value buffer 'title) (quri:render-uri url))
    ;; Add to history
    (add-history buffer url (quri:render-uri url))
    ;; In a full implementation, this would call the renderer
    (ffi-buffer-load buffer url)))

(export-always 'reload-buffer)
(defun reload-buffer (buffer)
  "Reload BUFFER's current URL."
  (load-url buffer (slot-value buffer 'url)))
