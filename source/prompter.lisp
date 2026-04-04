;;;; prompter.lisp - Prompter interface for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Prompter class
;;; ============================================================================

(define-class prompter ()
  ((prompt-buffer
    nil
    :type (or null prompt-buffer)
    :documentation "The current prompt buffer being displayed.")
   (window
    nil
    :type (or null window)
    :documentation "The window this prompter belongs to.")
   (ready-channel
    nil
    :documentation "Channel for signaling prompt completion.")
   (result
    nil
    :documentation "The result of the prompt.")
   (aborted-p
    nil
    :type boolean
    :documentation "Whether the prompt was aborted."))
  (:export-class-name-p t)
  (:export-accessor-names-p t)
  (:documentation "The prompter manages user input prompts."))

;;; ============================================================================
;;; Global prompter state
;;; ============================================================================

(defvar *prompter* nil
  "The current prompter instance.")

(export-always '*prompter*)

;;; ============================================================================
;;; Prompter initialization
;;; ============================================================================

(export-always 'make-prompter)
(defun make-prompter (&optional (window (current-window)))
  "Create a new prompter for WINDOW."
  (let ((prompter (make-instance 'prompter
                                 :window window
                                 :ready-channel (make-channel))))
    (setf *prompter* prompter)
    prompter))

;;; ============================================================================
;;; High-level prompt functions
;;; ============================================================================

(export-always 'prompt)
(defun prompt (prompt-text
               &key
                 (initial-value "")
                 (default-value nil)
                 (completion-function nil)
                 (validator nil)
                 (allow-empty-p t)
                 (password-p nil)
                 (multi-line-p nil))
  "Show a prompt and return the user's input.
This is a blocking call that waits for user input.

PROMPT-TEXT: The text to display.
INITIAL-VALUE: Initial input value.
DEFAULT-VALUE: Value returned if user submits empty input.
COMPLETION-FUNCTION: Function to generate completions.
VALIDATOR: Function to validate input.
ALLOW-EMPTY-P: Whether empty input is allowed.
PASSWORD-P: Whether to hide input.
MULTI-LINE-P: Whether multi-line input is allowed.

Returns:
- The input string if user completes the prompt
- NIL if user aborts (presses Escape)"
  (let* ((prompt-buffer (make-prompt-buffer
                         :prompt prompt-text
                         :initial-value initial-value
                         :default-value default-value
                         :completion-function completion-function
                         :validator validator
                         :allow-empty-p allow-empty-p
                         :password-p password-p
                         :multi-line-p multi-line-p))
         (window (current-window))
         (result nil))
    ;; Show the prompt
    (show-prompt-buffer prompt-buffer window)
    ;; Wait for result via channel
    ;; In a full implementation, this would use the event loop
    ;; For now, we'll use a simple approach
    (setf (slot-value prompt-buffer 'complete-input-hook)
          (make-handler (lambda (pb)
                          (declare (ignore pb))
                          ;; Signal completion
                          )))
    (setf (slot-value prompt-buffer 'abort-hook)
          (make-handler (lambda (pb)
                          (declare (ignore pb))
                          ;; Signal abort
                          )))
    ;; Process events until prompt is complete
    (setq result (process-prompt-events prompt-buffer))
    ;; Hide the prompt
    (hide-prompt-buffer prompt-buffer)
    ;; Return result
    (if (slot-value prompt-buffer 'input)
        (slot-value prompt-buffer 'input)
        default-value)))

(defun process-prompt-events (prompt-buffer)
  "Process events until PROMPT-BUFFER is complete.
This is a stub - a full implementation would use the event loop."
  (declare (ignore prompt-buffer))
  ;; In a full implementation, this would:
  ;; 1. Wait for key events
  ;; 2. Update prompt buffer input
  ;; 3. Update completions
  ;; 4. Handle Enter/Escape
  ;; For now, just return nil
  nil)

;;; ============================================================================
;;; Specialized prompt functions
;;; ============================================================================

(export-always 'prompt-for-string)
(defun prompt-for-string (prompt-text &key (initial-value "") (default-value nil))
  "Prompt for a string input."
  (prompt prompt-text
          :initial-value initial-value
          :default-value default-value
          :allow-empty-p t))

(export-always 'prompt-for-integer)
(defun prompt-for-integer (prompt-text &key (initial-value "0") (default-value 0))
  "Prompt for an integer input."
  (let ((validator (lambda (input)
                     (handler-case
                         (progn (parse-integer input) t)
                       (error () nil)))))
    (let ((result (prompt prompt-text
                          :initial-value initial-value
                          :validator validator
                          :allow-empty-p nil)))
      (if result
          (parse-integer result)
          default-value))))

(export-always 'prompt-for-float)
(defun prompt-for-float (prompt-text &key (initial-value "0.0") (default-value 0.0))
  "Prompt for a float input."
  (let ((validator (lambda (input)
                     (handler-case
                         (progn (read-from-string input) t)
                       (error () nil)))))
    (let ((result (prompt prompt-text
                          :initial-value initial-value
                          :validator validator
                          :allow-empty-p nil)))
      (if result
          (read-from-string result)
          default-value))))

(export-always 'prompt-for-yes-no)
(defun prompt-for-yes-no (prompt-text &key (default-value nil))
  "Prompt for yes/no input.
Returns T for yes, NIL for no."
  (let ((validator (lambda (input)
                     (member (string-trim " " (string-downcase input))
                             '("y" "yes" "n" "no")
                             :test #'string=))))
    (let ((result (prompt prompt-text
                          :validator validator
                          :allow-empty-p nil)))
      (if result
          (member (string-trim " " (string-downcase result))
                  '("y" "yes")
                  :test #'string=)
          default-value))))

(export-always 'prompt-for-choice)
(defun prompt-for-choice (prompt-text choices &key (initial-index 0))
  "Prompt user to choose from a list of CHOICES.
Returns the selected choice or NIL if aborted."
  (let ((completion-function (lambda (input)
                               (if (string-empty-p input)
                                   choices
                                   (remove-if-not (lambda (choice)
                                                    (search input (string choice)
                                                            :test #'char-equal))
                                                  choices)))))
    (let ((result (prompt prompt-text
                          :completion-function completion-function
                          :allow-empty-p nil)))
      (if (and result (find result choices :test #'string=))
          result
          nil))))

(export-always 'prompt-for-file)
(defun prompt-for-file (prompt-text &key (initial-value "") (must-exist-p t))
  "Prompt for a file path.
If MUST-EXIST-P is T, only existing files are accepted."
  (let ((validator (lambda (input)
                     (if must-exist-p
                         (probe-file input)
                         t))))
    (prompt prompt-text
            :initial-value initial-value
            :validator validator
            :allow-empty-p (not must-exist-p))))

(export-always 'prompt-for-directory)
(defun prompt-for-directory (prompt-text &key (initial-value ""))
  "Prompt for a directory path."
  (let ((validator (lambda (input)
                     (and (probe-file input)
                          (uiop:directory-pathname-p input)))))
    (prompt prompt-text
            :initial-value initial-value
            :validator validator
            :allow-empty-p nil)))

(export-always 'prompt-for-url)
(defun prompt-for-url (prompt-text &key (initial-value ""))
  "Prompt for a URL."
  (let ((validator (lambda (input)
                     (handler-case
                         (progn
                           (quri:uri input)
                           t)
                       (error () nil))))))
    (prompt prompt-text
            :initial-value initial-value
            :validator validator
            :allow-empty-p nil)))

(export-always 'prompt-for-password)
(defun prompt-for-password (prompt-text &key (confirm-p nil))
  "Prompt for a password.
If CONFIRM-P is T, prompt twice to confirm."
  (if confirm-p
      (loop
        (let ((pw1 (prompt prompt-text :password-p t :allow-empty-p nil))
              (pw2 (prompt "Confirm password: " :password-p t :allow-empty-p nil)))
          (when (and pw1 (string= pw1 pw2))
            (return pw1))))
      (prompt prompt-text :password-p t :allow-empty-p nil)))

;;; ============================================================================
;;; Command execution prompt
;;; ============================================================================

(export-always 'prompt-for-command)
(defun prompt-for-command ()
  "Prompt for a command name and execute it.
Similar to Emacs' M-x."
  (let* ((completion-function (lambda (input)
                                (if (string-empty-p input)
                                    (mapcar (lambda (cmd)
                                              (symbol-name (slot-value cmd 'name)))
                                            (list-commands))
                                    (mapcar (lambda (cmd)
                                              (symbol-name (slot-value cmd 'name)))
                                            (list-commands-by-prefix input)))))
         (command-name (prompt "M-x "
                               :completion-function completion-function
                               :allow-empty-p nil)))
    (when command-name
      (execute-command (intern (string-upcase command-name))))))

;;; ============================================================================
;;; Buffer switching prompt
;;; ============================================================================

(export-always 'prompt-for-buffer)
(defun prompt-for-buffer ()
  "Prompt for a buffer name and switch to it."
  (let* ((buffers (buffer-list))
         (completion-function (lambda (input)
                                (if (string-empty-p input)
                                    (mapcar (lambda (b) (title b)) buffers)
                                    (remove-if-not (lambda (title)
                                                     (search input title
                                                             :test #'char-equal))
                                                   (mapcar (lambda (b) (title b))
                                                           buffers)))))
         (buffer-name (prompt "Switch to buffer: "
                              :completion-function completion-function
                              :allow-empty-p nil)))
    (when buffer-name
      (switch-to-buffer buffer-name))))

;;; ============================================================================
;;; Prompt styles
;;; ============================================================================

(export-always 'prompt-style)
(defun prompt-style (type)
  "Return CSS style properties for prompt TYPE."
  (case type
    (:command '(:background "#333333" :foreground "#ffffff" :font "monospace"))
    (:search '(:background "#17a2b8" :foreground "#ffffff"))
    (:file '(:background "#28a745" :foreground "#ffffff"))
    (:url '(:background "#007acc" :foreground "#ffffff"))
    (:password '(:background "#6c757d" :foreground "#ffffff"))
    (otherwise '(:background "#333333" :foreground "#ffffff"))))

;;; ============================================================================
;;; Minibuffer-style prompting
;;; ============================================================================

(export-always 'minibuffer-read)
(defun minibuffer-read (prompt-text &key (initial-value ""))
  "Read input using minibuffer-style prompt.
Similar to Emacs' minibuffer."
  (prompt prompt-text :initial-value initial-value))

(export-always 'minibuffer-message)
(defun minibuffer-message (format-string &rest args)
  "Display a message in the minibuffer area."
  (apply #'echo format-string args))

(export-always 'with-minibuffer-message)
(defmacro with-minibuffer-message ((format-string &rest args) &body body)
  "Execute BODY while displaying message in minibuffer."
  `(unwind-protect
       (progn
         (minibuffer-message ,format-string ,@args)
         ,@body)
     (minibuffer-message "")))
