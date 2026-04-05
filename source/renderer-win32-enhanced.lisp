;;;; renderer-win32-enhanced.lisp - Enhanced Windows GUI Renderer
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Windows GUI Renderer - Enhanced Console Implementation
;;; Provides enhanced console-based interface as fallback for native GUI
;;; ============================================================================

;;; ----------------------------------------------------------------------------
;;; Global State
;;; ----------------------------------------------------------------------------

(defvar *win32-window-handle* nil
  "Handle to the current Windows window.")

(defvar *win32-initialized-p* nil
  "Whether Win32 renderer has been initialized.")

(defvar *gui-timer* nil
  "Timer for GUI updates.")

(defvar *last-url* nil
  "Last displayed URL for status update optimization.")

(defvar *last-title* nil
  "Last displayed title for status update optimization.")

;;; ----------------------------------------------------------------------------
;;; Enhanced Console GUI
;;; ----------------------------------------------------------------------------

(export-always 'show-enhanced-console-gui)
(defun show-enhanced-console-gui (&optional (buffer (current-buffer)))
  "Show enhanced console GUI with dynamic status."
  (let* ((url-str (if buffer (render-uri (url buffer)) "about:blank"))
         (title (if buffer (title buffer) "mnyxt"))
         (modes (if buffer (enabled-modes buffer) nil))
         (mode-str (format nil "~{~a~^, ~}" (mapcar #'mode-name modes)))
         (loading (if buffer (slot-value buffer 'loading-p) nil)))
    ;; Only update if content changed
    (unless (and (string= url-str *last-url*)
                 (string= title *last-title*))
      (setf *last-url* url-str
            *last-title* title)
      ;; Clear screen area and redraw
      (format t "~c[2J~c[H" #\Esc #\Esc)  ; Clear screen and home cursor
      (terpri)
      (format t "  ╔══════════════════════════════════════════════════════════════════════╗~%")
      (format t "  ║  mnyxt Browser v0.1.0                                        [GUI]   ║~%")
      (format t "  ╠══════════════════════════════════════════════════════════════════════╣~%")
      (format t "  ║  Title: ~a~64T║~%" (subseq (format nil "~a" title) 0 (min 58 (length (format nil "~a" title)))))
      (format t "  ║  URL:   ~a~64T║~%" (subseq url-str 0 (min 58 (length url-str))))
      (format t "  ║  Mode:  ~a~64T║~%" (if (string= mode-str "") "normal" mode-str))
      (format t "  ║  Status: ~a~60T║~%" (if loading "Loading..." "Ready"))
      (format t "  ╠══════════════════════════════════════════════════════════════════════╣~%")
      (format t "  ║  Keyboard Shortcuts:                                                 ║~%")
      (format t "  ║    C-l : Open URL      C-r : Reload      C-q : Quit                  ║~%")
      (format t "  ║    C-h : Back          C-j : Forward     C-t : New Tab               ║~%")
      (format t "  ║    C-w : Close Tab     C-p : Prompt      M-x : Execute Command       ║~%")
      (format t "  ║    F1  : Help          C-s : Search      C-d : Bookmark              ║~%")
      (format t "  ╚══════════════════════════════════════════════════════════════════════╝~%")
      (terpri)
      (finish-output))))

(export-always 'show-minimal-console-gui)
(defun show-minimal-console-gui (&optional (buffer (current-buffer)))
  "Show minimal console GUI status line."
  (let* ((url-str (if buffer (render-uri (url buffer)) "about:blank"))
         (title (if buffer (title buffer) "mnyxt"))
         (modes (if buffer (enabled-modes buffer) nil))
         (mode-str (format nil "[~{~a~^, ~}]" (mapcar #'mode-name modes))))
    (format t "~%[mnyxt] ~a | ~a ~a~%" title url-str mode-str)
    (finish-output)))

;;; ----------------------------------------------------------------------------
;;; Windows Message Boxes (via VBScript)
;;; ----------------------------------------------------------------------------

(export-always 'show-windows-message-enhanced)
(defun show-windows-message-enhanced (text &optional (title "mnyxt") (timeout 5))
  "Show a Windows message box using VBScript."
  (let ((vbs-file (merge-pathnames (format nil "temp_msg_~a.vbs" (get-universal-time))
                                   (uiop:temporary-directory))))
    (ensure-directories-exist vbs-file)
    ;; Write complete VBScript in one call
    (with-open-file (stream vbs-file :direction :output :if-exists :supersede)
      (format stream "Dim msg~%Set msg = CreateObject(\"WScript.Shell\")~%")
      (format stream "msg.Popup ~S, ~D, ~S, 64~%" text timeout title))
    (handler-case
        (uiop:run-program (list "cscript" "//nologo" (namestring vbs-file))
                          :output :string
                          :ignore-error-status t)
      (error ()
        (format t "~&[~a] ~a~%" title text)))
    (ignore-errors (delete-file vbs-file))
    t))

(export-always 'show-startup-message-enhanced)
(defun show-startup-message-enhanced ()
  "Show enhanced startup message."
  (format t "~&~%")
  (format t "═══════════════════════════════════════════════════════════~%")
  (format t "           mnyxt Browser v0.1.0 Starting...                ~%")
  (format t "═══════════════════════════════════════════════════════════~%")
  (format t "~%")
  (format t "  Welcome to mnyxt - A minimalist, keyboard-driven browser~%")
  (format t "~%")
  (format t "  Press C-l to open a URL~%")
  (format t "  Press C-q to quit~%")
  (format t "  Press F1 for help~%")
  (format t "~%")
  (finish-output))

;;; ----------------------------------------------------------------------------
;;; Window Creation and Management
;;; ----------------------------------------------------------------------------

(export-always 'create-gui-window-enhanced)
(defun create-gui-window-enhanced (title width height)
  "Create an enhanced GUI window for the browser."
  (format t "~&[WIN32] Creating window: ~a (~dx~a)~%" title width height)

  ;; Initialize
  (unless *win32-initialized-p*
    (format t "~&[WIN32] Initializing...~%")
    (setf *win32-initialized-p* t))

  ;; Create window representation
  (setf *win32-window-handle* (list :console-window title width height :visible nil))

  ;; Show startup message
  (show-startup-message-enhanced)

  ;; Show GUI
  (show-enhanced-console-gui)

  *win32-window-handle*)

(export-always 'show-gui-window-enhanced)
(defun show-gui-window-enhanced (window)
  "Show the GUI window."
  (declare (ignore window))
  (let ((handle (or *win32-window-handle*
                    (create-gui-window-enhanced "mnyxt" 1024 768))))
    (when (listp handle)
      (setf (getf handle :visible) t))
    (format t "~&[WIN32] Window shown~%")
    (show-enhanced-console-gui)))

;;; ----------------------------------------------------------------------------
;;; Event Handling
;;; ----------------------------------------------------------------------------

(export-always 'process-window-events-enhanced)
(defun process-window-events-enhanced ()
  "Process pending window events."
  (sleep 0.05)
  nil)

;;; ----------------------------------------------------------------------------
;;; Enhanced Event Loop
;;; ----------------------------------------------------------------------------

(export-always 'start-gui-event-loop-enhanced)
(defun start-gui-event-loop-enhanced (&optional (browser *browser*))
  "Start enhanced GUI event loop."
  (format t "~&[WIN32] Starting enhanced event loop...~%")
  (setf *event-loop-running* t)

  ;; Show startup message immediately
  (show-startup-message-enhanced)

  ;; Create initial window if needed
  (let ((window (or (current-window)
                    (progn
                      (format t "~&[WIN32] Creating initial window...~%")
                      (make-window :browser browser)))))
    (when window
      (format t "~&[WIN32] Showing window...~%")
      (show-gui-window-enhanced window)))

  ;; Show console GUI
  (show-enhanced-console-gui)

  ;; Main event loop
  (format t "~&[WIN32] Entering main loop...~%")
  (loop while *event-loop-running*
        do
        (process-window-events-enhanced)
        (process-events browser)
        ;; Update status line periodically
        (when (current-buffer)
          (show-enhanced-console-gui (current-buffer))))

  (format t "~&[WIN32] Event loop stopped~%"))

;;; ----------------------------------------------------------------------------
;;; FFI Functions for GUI
;;; ----------------------------------------------------------------------------

(export-always 'ffi-window-show-gui-enhanced)
(defun ffi-window-show-gui-enhanced (window)
  "Show WINDOW as a GUI window."
  (format t "~&[GUI] Showing window...~%")
  (show-gui-window-enhanced window)
  t)

(export-always 'ffi-window-set-size-enhanced)
(defun ffi-window-set-size-enhanced (window width height)
  "Set window size."
  (declare (ignore window width height))
  t)

(export-always 'ffi-window-set-position-enhanced)
(defun ffi-window-set-position-enhanced (window x y)
  "Set window position."
  (declare (ignore window x y))
  t)

(export-always 'ffi-window-focus-enhanced)
(defun ffi-window-focus-enhanced (window)
  "Focus window."
  (declare (ignore window))
  (format t "~&[GUI] Focusing window...~%")
  t)

(export-always 'ffi-window-fullscreen-enhanced)
(defun ffi-window-fullscreen-enhanced (window)
  "Toggle fullscreen."
  (declare (ignore window))
  (format t "~&[GUI] Toggling fullscreen...~%")
  t)

(export-always 'ffi-window-maximize-enhanced)
(defun ffi-window-maximize-enhanced (window)
  "Maximize window."
  (declare (ignore window))
  (format t "~&[GUI] Maximizing window...~%")
  t)

;;; ----------------------------------------------------------------------------
;;; Cleanup
;;; ----------------------------------------------------------------------------

(export-always 'shutdown-gui-enhanced)
(defun shutdown-gui-enhanced ()
  "Shutdown GUI and cleanup."
  (format t "~&[WIN32] Shutting down...~%")
  (when *gui-timer*
    (ignore-errors (bordeaux-threads:destroy-thread *gui-timer*)))
  (setf *win32-window-handle* nil)
  (setf *win32-initialized-p* nil)
  (setf *event-loop-running* nil)
  t)

;;; ----------------------------------------------------------------------------
;;; Initialization
;;; ----------------------------------------------------------------------------

(export-always 'initialize-win32-renderer)
(defun initialize-win32-renderer ()
  "Initialize Win32 renderer subsystem."
  (format t "~&[WIN32] Initializing renderer...~%")
  (setf *win32-initialized-p* t))
