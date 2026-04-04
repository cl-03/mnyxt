;;;; renderer.lisp - Renderer interface for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Renderer abstraction
;;; ============================================================================

;; This file provides the interface between mnyxt and the web renderer.
;; The default implementation is a stub that logs calls.
;; Actual renderer backends (cl-webkit, etc.) will override these functions.

;;; ============================================================================
;;; Buffer rendering functions
;;; ============================================================================

(export-always 'ffi-buffer-load)
(defun ffi-buffer-load (buffer url)
  "Load URL in BUFFER (FFI stub).
This function should be overridden by the actual renderer implementation."
  (format t "~&[RENDERER] Loading ~a in buffer ~a~%"
          (quri:render-uri (slot-value buffer 'url))
          (slot-value buffer 'id))
  ;; Simulate loading completion
  (setf (slot-value buffer 'loading-p) nil)
  (setf (slot-value buffer 'title) (quri:render-uri (slot-value buffer 'url))))

(export-always 'ffi-buffer-stop)
(defun ffi-buffer-stop (buffer)
  "Stop loading in BUFFER (FFI stub)."
  (format t "~&[RENDERER] Stopping load in buffer ~a~%"
          (slot-value buffer 'id))
  (setf (slot-value buffer 'loading-p) nil))

(export-always 'ffi-buffer-reload)
(defun ffi-buffer-reload (buffer)
  "Reload BUFFER (FFI stub)."
  (format t "~&[RENDERER] Reloading buffer ~a~%"
          (slot-value buffer 'id))
  (ffi-buffer-load buffer (slot-value buffer 'url)))

(export-always 'ffi-buffer-zoom-in)
(defun ffi-buffer-zoom-in (buffer)
  "Zoom in BUFFER (FFI stub)."
  (let ((zoom (slot-value buffer 'zoom)))
    (setf (slot-value buffer 'zoom) (min 500 (+ zoom 10)))
    (format t "~&[RENDERER] Zoom in buffer ~a: ~a%~%"
            (slot-value buffer 'id)
            (slot-value buffer 'zoom))))

(export-always 'ffi-buffer-zoom-out)
(defun ffi-buffer-zoom-out (buffer)
  "Zoom out BUFFER (FFI stub)."
  (let ((zoom (slot-value buffer 'zoom)))
    (setf (slot-value buffer 'zoom) (max 10 (- zoom 10)))
    (format t "~&[RENDERER] Zoom out buffer ~a: ~a%~%"
            (slot-value buffer 'id)
            (slot-value buffer 'zoom))))

(export-always 'ffi-buffer-zoom-reset)
(defun ffi-buffer-zoom-reset (buffer)
  "Reset BUFFER zoom to 100% (FFI stub)."
  (setf (slot-value buffer 'zoom) 100)
  (format t "~&[RENDERER] Zoom reset buffer ~a: 100%~%"
          (slot-value buffer 'id)))

(export-always 'ffi-buffer-evaluate-js)
(defun ffi-buffer-evaluate-js (buffer javascript &key callback)
  "Execute JAVASCRIPT in BUFFER (FFI stub).
If CALLBACK is provided, it will be called with the result."
  (format t "~&[RENDERER] Evaluating JS in buffer ~a: ~a~%"
          (slot-value buffer 'id)
          (subseq javascript 0 (min 50 (length javascript))))
  (when callback
    (funcall callback "JS result (stub)")))

(export-always 'ffi-buffer-get-property)
(defun ffi-buffer-get-property (buffer property)
  "Get PROPERTY from BUFFER (FFI stub)."
  (declare (ignore property))
  (format t "~&[RENDERER] Getting property from buffer ~a~%"
          (slot-value buffer 'id))
  nil)

(export-always 'ffi-buffer-set-property)
(defun ffi-buffer-set-property (buffer property value)
  "Set PROPERTY to VALUE in BUFFER (FFI stub)."
  (format t "~&[RENDERER] Setting property ~a in buffer ~a~%"
          property
          (slot-value buffer 'id))
  nil)

;;; ============================================================================
;;; Window rendering functions
;;; ============================================================================

(export-always 'ffi-window-show)
(defun ffi-window-show (window)
  "Show WINDOW (FFI stub)."
  (format t "~&[RENDERER] Showing window ~a~%"
          (slot-value window 'id)))

(export-always 'ffi-window-hide)
(defun ffi-window-hide (window)
  "Hide WINDOW (FFI stub)."
  (format t "~&[RENDERER] Hiding window ~a~%"
          (slot-value window 'id)))

(export-always 'ffi-window-focus)
(defun ffi-window-focus (window)
  "Focus WINDOW (FFI stub)."
  (format t "~&[RENDERER] Focusing window ~a~%"
          (slot-value window 'id)))

(export-always 'ffi-window-set-size)
(defun ffi-window-set-size (window width height)
  "Set WINDOW size to WIDTH x HEIGHT (FFI stub)."
  (format t "~&[RENDERER] Setting window ~a size to ~ax~a~%"
          (slot-value window 'id)
          width
          height))

(export-always 'ffi-window-set-position)
(defun ffi-window-set-position (window x y)
  "Set WINDOW position to X, Y (FFI stub)."
  (format t "~&[RENDERER] Setting window ~a position to (~a, ~a)~%"
          (slot-value window 'id)
          x
          y))

;;; ============================================================================
;;; Status and message buffer rendering
;;; ============================================================================

(export-always 'ffi-status-buffer-show)
(defun ffi-status-buffer-show (status-buffer)
  "Show STATUS-BUFFER (FFI stub)."
  (format t "~&[RENDERER] Showing status buffer for window ~a~%"
          (slot-value (slot-value status-buffer 'window) 'id)))

(export-always 'ffi-status-buffer-update)
(defun ffi-status-buffer-update (status-buffer)
  "Update STATUS-BUFFER display (FFI stub)."
  (format t "~&[RENDERER] Updating status buffer for window ~a~%"
          (slot-value (slot-value status-buffer 'window) 'id)))

(export-always 'ffi-message-buffer-show)
(defun ffi-message-buffer-show (message-buffer text &optional (type 'info))
  "Show MESSAGE-BUFFER with TEXT and TYPE (FFI stub)."
  (format t "~&[RENDERER] Message (~a): ~a~%" type text))

(export-always 'ffi-message-buffer-hide)
(defun ffi-message-buffer-hide (message-buffer)
  "Hide MESSAGE-BUFFER (FFI stub)."
  (format t "~&[RENDERER] Hiding message buffer~%"))

;;; ============================================================================
;;; Prompt buffer rendering
;;; ============================================================================

(export-always 'ffi-prompt-buffer-show)
(defun ffi-prompt-buffer-show (prompt-buffer)
  "Show PROMPT-BUFFER (FFI stub)."
  (format t "~&[RENDERER] Showing prompt buffer: ~a~%"
          (slot-value prompt-buffer 'prompt)))

(export-always 'ffi-prompt-buffer-hide)
(defun ffi-prompt-buffer-hide (prompt-buffer)
  "Hide PROMPT-BUFFER (FFI stub)."
  (format t "~&[RENDERER] Hiding prompt buffer~%"))

(export-always 'ffi-prompt-buffer-update)
(defun ffi-prompt-buffer-update (prompt-buffer)
  "Update PROMPT-BUFFER display (FFI stub)."
  (format t "~&[RENDERER] Updating prompt buffer~%"))

(export-always 'ffi-prompt-buffer-set-completions)
(defun ffi-prompt-buffer-set-completions (prompt-buffer completions)
  "Set completions for PROMPT-BUFFER (FFI stub)."
  (format t "~&[RENDERER] Setting ~a completions~%" (length completions)))

;;; ============================================================================
;;; Input handling
;;; ============================================================================

(export-always 'ffi-grab-keyboard)
(defun ffi-grab-keyboard (window)
  "Grab keyboard focus for WINDOW (FFI stub)."
  (format t "~&[RENDERER] Grabbing keyboard for window ~a~%"
          (slot-value window 'id)))

(export-always 'ffi-ungrab-keyboard)
(defun ffi-ungrab-keyboard (window)
  "Release keyboard grab for WINDOW (FFI stub)."
  (format t "~&[RENDERER] Ungrabbing keyboard for window ~a~%"
          (slot-value window 'id)))

(export-always 'ffi-set-key-handler)
(defun ffi-set-key-handler (window key handler)
  "Set KEY handler for WINDOW (FFI stub)."
  (format t "~&[RENDERER] Setting key handler for ~a in window ~a~%"
          key
          (slot-value window 'id)))

;;; ============================================================================
;;; Resource loading
;;; ============================================================================

(export-always 'ffi-set-resource-handler)
(defun ffi-set-resource-handler (buffer handler)
  "Set resource load HANDLER for BUFFER (FFI stub)."
  (format t "~&[RENDERER] Setting resource handler for buffer ~a~%"
          (slot-value buffer 'id)))

(export-always 'ffi-block-resource)
(defun ffi-block-resource (buffer url)
  "Block resource at URL for BUFFER (FFI stub)."
  (format t "~&[RENDERER] Blocking resource: ~a~%" url))

;;; ============================================================================
;;; Download handling
;;; ============================================================================

(export-always 'ffi-download-start)
(defun ffi-download-start (url destination)
  "Start downloading URL to DESTINATION (FFI stub)."
  (format t "~&[RENDERER] Starting download: ~a -> ~a~%" url destination))

(export-always 'ffi-download-cancel)
(defun ffi-download-cancel (download-id)
  "Cancel download with DOWNLOAD-ID (FFI stub)."
  (format t "~&[RENDERER] Cancelling download: ~a~%" download-id))

(export-always 'ffi-download-pause)
(defun ffi-download-pause (download-id)
  "Pause download with DOWNLOAD-ID (FFI stub)."
  (format t "~&[RENDERER] Pausing download: ~a~%" download-id))

(export-always 'ffi-download-resume)
(defun ffi-download-resume (download-id)
  "Resume download with DOWNLOAD-ID (FFI stub)."
  (format t "~&[RENDERER] Resuming download: ~a~%" download-id))

;;; ============================================================================
;;; Cookie management
;;; ============================================================================

(export-always 'ffi-get-cookies)
(defun ffi-get-cookies (uri)
  "Get cookies for URI (FFI stub)."
  (format t "~&[RENDERER] Getting cookies for: ~a~%" uri)
  nil)

(export-always 'ffi-set-cookie)
(defun ffi-set-cookie (uri name value)
  "Set cookie NAME to VALUE for URI (FFI stub)."
  (format t "~&[RENDERER] Setting cookie ~a for: ~a~%" name uri))

(export-always 'ffi-clear-cookies)
(defun ffi-clear-cookies ()
  "Clear all cookies (FFI stub)."
  (format t "~&[RENDERER] Clearing all cookies~%"))

;;; ============================================================================
;;; Search functionality
;;; ============================================================================

(export-always 'ffi-buffer-search)
(defun ffi-buffer-search (buffer text &key case-sensitive forward-p wrap-p)
  "Search for TEXT in BUFFER (FFI stub)."
  (format t "~&[RENDERER] Searching for '~a' in buffer ~a~%"
          text
          (slot-value buffer 'id))
  nil)

(export-always 'ffi-buffer-search-next)
(defun ffi-buffer-search-next (buffer)
  "Find next search result in BUFFER (FFI stub)."
  (format t "~&[RENDERER] Finding next search result in buffer ~a~%"
          (slot-value buffer 'id))
  nil)

(export-always 'ffi-buffer-search-prev)
(defun ffi-buffer-search-prev (buffer)
  "Find previous search result in BUFFER (FFI stub)."
  (format t "~&[RENDERER] Finding previous search result in buffer ~a~%"
          (slot-value buffer 'id))
  nil)

(export-always 'ffi-buffer-search-clear)
(defun ffi-buffer-search-clear (buffer)
  "Clear search in BUFFER (FFI stub)."
  (format t "~&[RENDERER] Clearing search in buffer ~a~%"
          (slot-value buffer 'id)))
