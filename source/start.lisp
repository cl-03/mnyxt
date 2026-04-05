;;;; start.lisp - Startup and initialization for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Command line options
;;; ============================================================================

(defparameter *command-line-options* nil
  "Parsed command line options.")

(defvar *show-version* nil
  "Show version information.")

(defvar *show-help* nil
  "Show help message.")

(defvar *config-file-override* nil
  "Override config file path.")

(defvar *profile* "default"
  "Browser profile to use.")

(defvar *headless-mode* nil
  "Run in headless mode.")

(defvar *repl-mode* nil
  "Run in REPL mode (for development).")

(defvar *urls-to-open* nil
  "URLs to open on startup.")

;;; ============================================================================
;;; Version information
;;; ============================================================================

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter +mnyxt-version+ "0.1.0"
    "Version of mnyxt.")

  (defparameter +mnyxt-name+ "mnyxt"
    "Name of the application."))

(export-always 'version-string)
(defun version-string ()
  "Return the version string."
  (format nil "~a version ~a" +mnyxt-name+ +mnyxt-version+))

(export-always 'print-version)
(defun print-version ()
  "Print version information to stdout."
  (format t "~a~%" (version-string))
  (format t "  Built with SBCL ~a~%" (lisp-implementation-version))
  (format t "  Running on ~a~%" (software-type)))

;;; ============================================================================
;;; Help message
;;; ============================================================================

(export-always 'print-help)
(defun print-help ()
  "Print help message to stdout."
  (format t "~
~a (~a) - A minimalist, keyboard-driven web browser

Usage: mnyxt [OPTIONS] [URLs...]

Options:
  -h, --help              Show this help message
  -v, --version           Show version information
  -c, --config FILE       Use FILE as config file
  -p, --profile NAME      Use profile NAME (default: default)
  --headless              Run in headless mode (no GUI)
  --repl                  Start REPL after initialization
  --no-config             Don't load user config
  --debug                 Enable debug output

Examples:
  mnyxt                           # Start browser
  mnyxt https://example.com       # Open URL
  mnyxt --headless --repl         # Headless mode with REPL
  mnyxt -p work                   # Use 'work' profile

Configuration:
  Config file location: ~a
  Data directory: ~a
  Cache directory: ~a

For more information, see the documentation at:
https://github.com/your-org/mnyxt
~%"
          +mnyxt-name+
          +mnyxt-version+
          *config-file*
          *user-data-dir*
          *user-cache-dir*))

;;; ============================================================================
;;; Command line parsing
;;; ============================================================================

(export-always 'parse-command-line)
(defun parse-command-line (args)
  "Parse command line arguments ARGS.
Returns a plist of options and sets global variables."
  (let ((options nil)
        (urls nil)
        (i 0)
        (len (length args)))
    (loop while (< i len)
          do
          (let ((arg (nth i args)))
            (cond
              ;; Long options
              ((string= arg "--help")
               (setf *show-help* t))
              ((string= arg "--version")
               (setf *show-version* t))
              ((string= arg "--headless")
               (setf *headless-mode* t))
              ((string= arg "--repl")
               (setf *repl-mode* t))
              ((string= arg "--no-config")
               (setf *config-file-override* :none))
              ((string= arg "--debug")
               (setf *headless-p* t)) ; Enable debug output
              ((string= arg "--config")
               (incf i)
               (when (< i len)
                 (setf *config-file-override* (pathname (nth i args)))))
              ((string= arg "--profile")
               (incf i)
               (when (< i len)
                 (setf *profile* (nth i args))))
              ((string= arg "--")
               ;; End of options, rest are URLs
               (setf urls (subseq args (1+ i)))
               (return))
              ;; Short options
              ((string= arg "-h")
               (setf *show-help* t))
              ((string= arg "-v")
               (setf *show-version* t))
              ((string= arg "-c")
               (incf i)
               (when (< i len)
                 (setf *config-file-override* (pathname (nth i args)))))
              ((string= arg "-p")
               (incf i)
               (when (< i len)
                 (setf *profile* (nth i args))))
              ;; URL or file
              ((or (str:starts-with-p "http://" arg)
                   (str:starts-with-p "https://" arg)
                   (str:starts-with-p "file://" arg))
               (push arg urls))
              ((and (>= (length arg) 1)
                    (char/= (char arg 0) #\-))
               ;; Unknown option
               (format *error-output* "Unknown option: ~a~%" arg))
              (t
               ;; Assume it's a URL or file path
               (push arg urls))))
          (incf i))
    ;; Store results
    (setf *urls-to-open* (nreverse urls))
    (setf *command-line-options* options)
    options))

;;; ============================================================================
;;; Initialization
;;; ============================================================================

(export-always 'initialize-mnyxt)
(defun initialize-mnyxt (&key
                         (headless-p *headless-mode*)
                         (repl-p *repl-mode*)
                         (config-file *config-file-override*))
  "Initialize mnyxt browser.

HEADLESS-P: If T, run without GUI.
REPL-P: If T, start REPL after initialization.
CONFIG-FILE: Path to config file, or :NONE to skip loading config."
  ;; Set global flags
  (setf *headless-p* headless-p)
  (setf *run-from-repl-p* repl-p)
  ;; Initialize subsystems
  (format t "~&[MNYXT] Initializing...~%")
  ;; Initialize user directories
  (ensure-directories)
  ;; Initialize history
  (initialize-history)
  ;; Initialize bookmarks
  (initialize-bookmarks)
  ;; Create browser instance
  (let ((browser (make-browser :headless-p headless-p
                               :profile-name *profile*)))
    ;; Override config file if specified
    (when (eq config-file :none)
      (format t "~&[MNYXT] Skipping user config~%"))
    (when (and (pathnamep config-file)
               (not (eq config-file *config-file*)))
      (setf *config-file* config-file)
      (load-user-config browser))
    ;; Create initial window
    (unless headless-p
      (make-window :browser browser))
    browser))

;;; ============================================================================
;;; Main entry point
;;; ============================================================================

(export-always 'main)
(defun main (&optional args)
  "Main entry point for mnyxt.
ARGS is the command line arguments (excluding program name)."
  ;; Get command line arguments - use sb-ext:*posix-argv* if args not provided
  (when (null args)
    (setf args (if (boundp 'sb-ext:*posix-argv*)
                   (cdr sb-ext:*posix-argv*)
                   (cdr (uiop:command-line-arguments)))))
  ;; Parse command line
  (parse-command-line args)
  ;; Show help/version if requested
  (when *show-help*
    (print-help)
    (uiop:quit 0))
  (when *show-version*
    (print-version)
    (uiop:quit 0))
  ;; Initialize browser
  (let ((browser (initialize-mnyxt)))
    ;; Open URLs
    (when *urls-to-open*
      (dolist (url *urls-to-open*)
        (make-buffer :url url :browser browser)))
    ;; Start REPL if requested
    (when *repl-mode*
      (format t "~&~a~%" (version-string))
      (format t "~&Type (quit) to exit, (help) for more information.~%")
      (repl-loop browser))
    ;; Start event loop (in full implementation)
    (unless *repl-mode*
      (start-event-loop browser))))

;;; ============================================================================
;;; REPL loop
;;; ============================================================================

(export-always 'repl-loop)
(defun repl-loop (&optional (browser *browser*))
  "Run a REPL loop for interacting with the browser.
Exits when user types 'quit' or 'exit'."
  (format t "~&[MNYXT REPL] Type commands or Lisp expressions.~%")
  (loop
    (format t "~&mnyxt> ")
    (finish-output)
    (let ((input (read-line *standard-input* nil)))
      (when (or (null input)
                (member input '("quit" "exit" "(quit)" "(exit)")
                        :test #'string=))
        (return))
      ;; Evaluate input
      (handler-case
          (let ((result (eval (read-from-string input))))
            (when result
              (format t "~&=> ~a~%" result)))
        (error (e)
          (format t "~&Error: ~a~%" e))))))

(export-always 'help)
(defun help ()
  "Print help for REPL commands."
  (format t "~
REPL Commands:
  (quit)              Exit the REPL
  (help)              Show this help
  (version)           Show version
  (browser)           Get current browser
  (window)            Get current window
  (buffer)            Get current buffer
  (buffers)           List all buffers
  (windows)           List all windows
  (open \"url\")      Open URL in new buffer
  (close)             Close current buffer
  (reload)            Reload current buffer
  (back)              Go back in history
  (forward)           Go forward in history
  (search \"query\")  Search the web
  (cmd \"name\")      Execute command by name

All Lisp expressions are also accepted.
~%"))

;;; ============================================================================
;;; Event loop
;;; ============================================================================

(defvar *event-loop-running* nil
  "Whether the event loop is running.")

(export-always 'start-event-loop)
(defun start-event-loop (&optional (browser *browser*))
  "Start the main event loop.
On Windows, this will try to show a GUI window."
  (setf *event-loop-running* t)

  ;; Check if headless mode
  (when *headless-p*
    (format t "~&[MNYXT] Running in headless mode...~%")
    (loop while *event-loop-running*
          do
          (sleep 0.1)
          (process-events browser))
    (return-from start-event-loop))

  ;; Check if we're on Windows (software-type returns "Win32" string)
  (if (search "Win" (software-type) :test #'char-equal)
      ;; Windows: try to show GUI
      (progn
        (format t "~&[MNYXT] Windows detected, starting GUI...~%")
        (start-gui-event-loop browser))
      ;; Non-Windows: use console mode
      (progn
        (format t "~&[MNYXT] Starting event loop...~%")
        (loop while *event-loop-running*
              do
              (sleep 0.1)
              (process-events browser)))))

(export-always 'stop-event-loop)
(defun stop-event-loop ()
  "Stop the main event loop."
  (setf *event-loop-running* nil)
  (format t "~&[MNYXT] Stopping event loop...~%"))

(defun process-events (&optional (browser *browser*))
  "Process pending events.
In a full implementation, this would call gtk:main-iteration."
  (declare (ignore browser))
  ;; Stub - would process GTK events, timers, etc.
  )

;;; ============================================================================
;;; Auto-config support
;;; ============================================================================

(export-always 'load-auto-config)
(defun load-auto-config ()
  "Load auto-configuration file if it exists."
  (when (file-exists-p *auto-config-file*)
    (load *auto-config-file*)))

(export-always 'save-auto-config)
(defun save-auto-config (config-forms)
  "Save auto-configuration forms to file."
  (let ((content (if (file-exists-p *auto-config-file*)
                     (read-file-content *auto-config-file*)
                     "")))
    (with-open-file (stream *auto-config-file*
                            :direction :output
                            :if-exists :supersede)
      (format stream "~a~%" content)
      (dolist (form config-forms)
        (format stream "~s~%" form)))))

;;; ============================================================================
;;; Package finalization
;;; ============================================================================

;; Export main entry point
(export-always 'main)

;; Initialize on load
(format t "~&[MNYXT] Package loaded.~%")
