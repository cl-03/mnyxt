;;;; prompt-buffer.lisp - Prompt buffer for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Prompt buffer class
;;; ============================================================================

(defclass prompt-buffer ()
  ((prompt-text
    :initarg :prompt-text
    :initform ""
    :accessor prompt-text
    :type string
    :documentation "The prompt text shown to the user.")
   (input
    :initarg :input
    :initform ""
    :accessor input
    :type string
    :documentation "Current user input.")
   (cursor-position
    :initarg :cursor-position
    :initform 0
    :accessor cursor-position
    :type integer
    :documentation "Current cursor position in input.")
   (default-value
    :initarg :default-value
    :initform nil
    :accessor default-value
    :type (or null string)
    :documentation "Default value for the prompt.")
   (initial-value
    :initarg :initial-value
    :initform nil
    :accessor initial-value
    :type (or null string)
    :documentation "Initial value shown in the input field.")
   (input-hook
    :initarg :input-hook
    :initform (make-instance 'hook-prompt-buffer)
    :accessor input-hook
    :type hook
    :documentation "Hook run when input changes.")
   (complete-input-hook
    :initarg :complete-input-hook
    :initform (make-instance 'hook-prompt-buffer)
    :accessor complete-input-hook
    :type hook
    :documentation "Hook run when input is completed (Enter pressed).")
   (abort-hook
    :initarg :abort-hook
    :initform (make-instance 'hook-prompt-buffer)
    :accessor abort-hook
    :type hook
    :documentation "Hook run when prompt is aborted (Escape pressed).")
   (history
    :initarg :history
    :initform (make-array 100 :fill-pointer 0 :adjustable t)
    :accessor history
    :type vector
    :documentation "Input history for this prompt.")
   (history-index
    :initarg :history-index
    :initform -1
    :accessor history-index
    :type integer
    :documentation "Current position in history.")
   (completions
    :initarg :completions
    :initform nil
    :accessor completions
    :type (or null list)
    :documentation "List of completion candidates.")
   (completion-function
    :initarg :completion-function
    :initform nil
    :accessor completion-function
    :type (or null function)
    :documentation "Function to generate completions.")
   (case-sensitive-p
    :initarg :case-sensitive-p
    :initform nil
    :accessor case-sensitive-p
    :type boolean
    :documentation "Whether completion is case-sensitive.")
   (allow-empty-p
    :initarg :allow-empty-p
    :initform t
    :accessor allow-empty-p
    :type boolean
    :documentation "Whether empty input is allowed.")
   (password-p
    :initarg :password-p
    :initform nil
    :accessor password-p
    :type boolean
    :documentation "Whether this is a password prompt (hide input).")
   (multi-line-p
    :initarg :multi-line-p
    :initform nil
    :accessor multi-line-p
    :type boolean
    :documentation "Whether multi-line input is allowed.")
   (validator
    :initarg :validator
    :initform nil
    :accessor validator
    :type (or null function)
    :documentation "Function to validate input. Returns T if valid."))
  (:documentation "A buffer for prompting user input."))

;; Export class name
(eval-when (:compile-toplevel :load-toplevel :execute)
  (export 'prompt-buffer))

(defmethod print-object ((prompt-buffer prompt-buffer) stream)
  "Print prompt buffer representation."
  (print-unreadable-object (prompt-buffer stream :type t)
    (format stream "~a"
            (subseq (slot-value prompt-buffer 'prompt-text) 0
                    (min 30 (length (slot-value prompt-buffer 'prompt-text)))))))

;;; ============================================================================
;;; Prompt buffer creation
;;; ============================================================================

(export-always 'make-prompt-buffer)
(defun make-prompt-buffer (&key
                           (prompt-text "M-x ")
                           (initial-value nil)
                           (default-value nil)
                           (completion-function nil)
                           (validator nil)
                           (allow-empty-p t)
                           (password-p nil)
                           (multi-line-p nil)
                           (case-sensitive-p nil))
  "Create a new prompt buffer.

PROMPT-TEXT: The text to display.
INITIAL-VALUE: Initial input value.
DEFAULT-VALUE: Default value if user submits empty input.
COMPLETION-FUNCTION: Function to generate completions.
VALIDATOR: Function to validate input.
ALLOW-EMPTY-P: Whether empty input is allowed.
PASSWORD-P: Whether to hide input.
MULTI-LINE-P: Whether multi-line input is allowed."
  (let ((prompt-buffer (make-instance 'prompt-buffer
                                      :prompt-text prompt-text
                                      :initial-value initial-value
                                      :default-value default-value
                                      :completion-function completion-function
                                      :validator validator
                                      :allow-empty-p allow-empty-p
                                      :password-p password-p
                                      :multi-line-p multi-line-p
                                      :case-sensitive-p case-sensitive-p)))
    ;; Set initial value
    (when initial-value
      (setf (slot-value prompt-buffer 'input) initial-value)
      (setf (slot-value prompt-buffer 'cursor-position) (length initial-value)))
    prompt-buffer))

;;; ============================================================================
;;; Prompt display
;;; ============================================================================

(export-always 'show-prompt-buffer)
(defun show-prompt-buffer (prompt-buffer &optional (window (current-window)))
  "Show PROMPT-BUFFER in WINDOW."
  (when prompt-buffer
    ;; Add to window's prompt buffer stack
    (push-prompt-buffer prompt-buffer window)
    ;; Show in renderer
    (ffi-prompt-buffer-show prompt-buffer)))

(export-always 'hide-prompt-buffer)
(defun hide-prompt-buffer (&optional (prompt-buffer (current-prompt-buffer)))
  "Hide the current prompt buffer."
  (when prompt-buffer
    (ffi-prompt-buffer-hide prompt-buffer)
    ;; Remove from window's prompt buffer stack
    (pop-prompt-buffer)))

(export-always 'hide-prompt-buffer-stack)
(defun hide-prompt-buffer-stack (&optional (window (current-window)))
  "Hide all prompt buffers in WINDOW's stack."
  (let ((prompt-buffers (slot-value window 'active-prompt-buffers)))
    (dolist (pb prompt-buffers)
      (ffi-prompt-buffer-hide pb))
    (setf (slot-value window 'active-prompt-buffers) nil)))

;;; ============================================================================
;;; Input handling
;;; ============================================================================

(export-always 'prompt-buffer-insert)
(defun prompt-buffer-insert (char &optional (prompt-buffer (current-prompt-buffer)))
  "Insert CHAR at cursor position in PROMPT-BUFFER."
  (when prompt-buffer
    (let* ((input (slot-value prompt-buffer 'input))
           (pos (slot-value prompt-buffer 'cursor-position))
           (new-input (concatenate 'string
                                   (subseq input 0 pos)
                                   (string char)
                                   (subseq input pos))))
      (setf (slot-value prompt-buffer 'input) new-input)
      (setf (slot-value prompt-buffer 'cursor-position) (1+ pos))
      ;; Run input hook
      (run-hook (slot-value prompt-buffer 'input-hook) prompt-buffer)
      ;; Update completions
      (update-completions prompt-buffer))))

(export-always 'prompt-buffer-delete-backward)
(defun prompt-buffer-delete-backward (&optional (prompt-buffer (current-prompt-buffer)))
  "Delete character before cursor in PROMPT-BUFFER."
  (when prompt-buffer
    (let* ((input (slot-value prompt-buffer 'input))
           (pos (slot-value prompt-buffer 'cursor-position)))
      (when (> pos 0)
        (let ((new-input (concatenate 'string
                                      (subseq input 0 (1- pos))
                                      (subseq input pos))))
          (setf (slot-value prompt-buffer 'input) new-input)
          (setf (slot-value prompt-buffer 'cursor-position) (1- pos))
          ;; Run input hook
          (run-hook (slot-value prompt-buffer 'input-hook) prompt-buffer)
          ;; Update completions
          (update-completions prompt-buffer))))))

(export-always 'prompt-buffer-delete-forward)
(defun prompt-buffer-delete-forward (&optional (prompt-buffer (current-prompt-buffer)))
  "Delete character at cursor position in PROMPT-BUFFER."
  (when prompt-buffer
    (let* ((input (slot-value prompt-buffer 'input))
           (pos (slot-value prompt-buffer 'cursor-position))
           (len (length input)))
      (when (< pos len)
        (let ((new-input (concatenate 'string
                                      (subseq input 0 pos)
                                      (subseq input (1+ pos)))))
          (setf (slot-value prompt-buffer 'input) new-input)
          ;; Run input hook
          (run-hook (slot-value prompt-buffer 'input-hook) prompt-buffer)
          ;; Update completions
          (update-completions prompt-buffer))))))

(export-always 'prompt-buffer-move-cursor)
(defun prompt-buffer-move-cursor (direction &optional (prompt-buffer (current-prompt-buffer)))
  "Move cursor in PROMPT-BUFFER.
DIRECTION can be :left, :right, :home, or :end."
  (when prompt-buffer
    (let* ((input (slot-value prompt-buffer 'input))
           (len (length input))
           (pos (slot-value prompt-buffer 'cursor-position)))
      (setf (slot-value prompt-buffer 'cursor-position)
            (case direction
              (:left (max 0 (1- pos)))
              (:right (min len (1+ pos)))
              (:home 0)
              (:end len)
              (otherwise pos))))))

(export-always 'prompt-buffer-clear)
(defun prompt-buffer-clear (&optional (prompt-buffer (current-prompt-buffer)))
  "Clear input in PROMPT-BUFFER."
  (when prompt-buffer
    (setf (slot-value prompt-buffer 'input) "")
    (setf (slot-value prompt-buffer 'cursor-position) 0)
    (setf (slot-value prompt-buffer 'completions) nil)
    ;; Run input hook
    (run-hook (slot-value prompt-buffer 'input-hook) prompt-buffer)))

;;; ============================================================================
;;; Input completion
;;; ============================================================================

(defun update-completions (&optional (prompt-buffer (current-prompt-buffer)))
  "Update completions for PROMPT-BUFFER."
  (when prompt-buffer
    (let ((completion-fn (slot-value prompt-buffer 'completion-function)))
      (when completion-fn
        (let ((input (slot-value prompt-buffer 'input))
              (completions (funcall completion-fn input)))
          (setf (slot-value prompt-buffer 'completions) completions)
          (ffi-prompt-buffer-set-completions prompt-buffer completions))))))

(export-always 'prompt-buffer-complete)
(defun prompt-buffer-complete (&optional (prompt-buffer (current-prompt-buffer)))
  "Complete input in PROMPT-BUFFER.
If multiple completions, show them.
If single completion, insert it."
  (when prompt-buffer
    (let ((completions (slot-value prompt-buffer 'completions)))
      (when completions
        (cond
          ((null completions)
           ;; No completions
           nil)
          ((null (cdr completions))
           ;; Single completion - insert it
           (setf (slot-value prompt-buffer 'input) (car completions))
           (setf (slot-value prompt-buffer 'cursor-position)
                 (length (car completions))))
          (t
           ;; Multiple completions - find common prefix
           (let ((prefix (common-prefix completions)))
             (when (and prefix
                        (> (length prefix)
                           (length (slot-value prompt-buffer 'input))))
               (setf (slot-value prompt-buffer 'input) prefix)
               (setf (slot-value prompt-buffer 'cursor-position) (length prefix))))))))))

(defun common-prefix (strings)
  "Find the common prefix of a list of strings."
  (if (null strings)
      ""
      (let ((first (car strings)))
        (loop with len = (length first)
              for i from 0 below len
              while (every (lambda (s)
                             (and (< i (length s))
                                  (char= (char first i) (char s i))))
                           (cdr strings))
              finally (return (subseq first 0 i))))))

(export-always 'prompt-buffer-next-completion)
(defun prompt-buffer-next-completion (&optional (prompt-buffer (current-prompt-buffer)))
  "Select next completion in PROMPT-BUFFER."
  (declare (ignore prompt-buffer))
  ;; Stub - would cycle through completions
  nil)

(export-always 'prompt-buffer-prev-completion)
(defun prompt-buffer-prev-completion (&optional (prompt-buffer (current-prompt-buffer)))
  "Select previous completion in PROMPT-BUFFER."
  (declare (ignore prompt-buffer))
  ;; Stub - would cycle through completions
  nil)

;;; ============================================================================
;;; Input validation and submission
;;; ============================================================================

(export-always 'prompt-buffer-validate)
(defun prompt-buffer-validate (&optional (prompt-buffer (current-prompt-buffer)))
  "Validate input in PROMPT-BUFFER.
Returns T if input is valid, NIL otherwise."
  (if (not prompt-buffer)
      nil
      (let* ((input (slot-value prompt-buffer 'input))
             (validator (slot-value prompt-buffer 'validator))
             (allow-empty-p (slot-value prompt-buffer 'allow-empty-p)))
        (cond
          ((and (string-empty-p input) (not allow-empty-p))
           nil)
          (validator
           (funcall validator input))
          (t
           t)))))

(export-always 'prompt-buffer-complete-input)
(defun prompt-buffer-complete-input (&optional (prompt-buffer (current-prompt-buffer)))
  "Complete input submission in PROMPT-BUFFER.
Validates input and runs complete-input-hook if valid."
  (when prompt-buffer
    (if (prompt-buffer-validate prompt-buffer)
        (progn
          (run-hook (slot-value prompt-buffer 'complete-input-hook) prompt-buffer)
          t)
        nil)))

(export-always 'prompt-buffer-abort)
(defun prompt-buffer-abort (&optional (prompt-buffer (current-prompt-buffer)))
  "Abort prompt and hide prompt buffer."
  (when prompt-buffer
    (run-hook (slot-value prompt-buffer 'abort-hook) prompt-buffer)
    (hide-prompt-buffer prompt-buffer)))

;;; ============================================================================
;;; History navigation
;;; ============================================================================

(export-always 'prompt-buffer-history-previous)
(defun prompt-buffer-history-previous (&optional (prompt-buffer (current-prompt-buffer)))
  "Navigate to previous history entry in PROMPT-BUFFER."
  (when prompt-buffer
    (let* ((history (slot-value prompt-buffer 'history))
           (index (slot-value prompt-buffer 'history-index)))
      (when (> index 0)
        (decf (slot-value prompt-buffer 'history-index))
        (let ((entry (aref history (slot-value prompt-buffer 'history-index))))
          (when entry
            (setf (slot-value prompt-buffer 'input) entry)
            (setf (slot-value prompt-buffer 'cursor-position) (length entry))))))))

(export-always 'prompt-buffer-history-next)
(defun prompt-buffer-history-next (&optional (prompt-buffer (current-prompt-buffer)))
  "Navigate to next history entry in PROMPT-BUFFER."
  (when prompt-buffer
    (let* ((history (slot-value prompt-buffer 'history))
           (index (slot-value prompt-buffer 'history-index))
           (max-index (1- (fill-pointer history))))
      (when (< index max-index)
        (incf (slot-value prompt-buffer 'history-index))
        (let ((entry (aref history (slot-value prompt-buffer 'history-index))))
          (when entry
            (setf (slot-value prompt-buffer 'input) entry)
            (setf (slot-value prompt-buffer 'cursor-position) (length entry))))))))

(export-always 'prompt-buffer-add-history)
(defun prompt-buffer-add-history (input &optional (prompt-buffer (current-prompt-buffer)))
  "Add INPUT to PROMPT-BUFFER history."
  (when prompt-buffer
    (let ((history (slot-value prompt-buffer 'history)))
      ;; Don't add duplicates
      (unless (and (> (fill-pointer history) 0)
                   (string= input (aref history (1- (fill-pointer history)))))
        (vector-push-extend input history)
        (setf (slot-value prompt-buffer 'history-index)
              (fill-pointer history))))))

;;; ============================================================================
;;; Input retrieval
;;; ============================================================================

(export-always 'prompt-buffer-input)
(defun prompt-buffer-input (&optional (prompt-buffer (current-prompt-buffer)))
  "Return the current input in PROMPT-BUFFER."
  (when prompt-buffer
    (slot-value prompt-buffer 'input)))

(export-always '(setf prompt-buffer-input))
(defun (setf prompt-buffer-input) (value &optional (prompt-buffer (current-prompt-buffer)))
  "Set the input in PROMPT-BUFFER."
  (when prompt-buffer
    (setf (slot-value prompt-buffer 'input) value)
    (setf (slot-value prompt-buffer 'cursor-position) (length value))))

(export-always 'prompt-buffer-cursor-position)
(defun prompt-buffer-cursor-position (&optional (prompt-buffer (current-prompt-buffer)))
  "Return the cursor position in PROMPT-BUFFER."
  (when prompt-buffer
    (slot-value prompt-buffer 'cursor-position)))

(export-always 'prompt-buffer-completions)
(defun prompt-buffer-completions (&optional (prompt-buffer (current-prompt-buffer)))
  "Return the completions for PROMPT-BUFFER."
  (when prompt-buffer
    (slot-value prompt-buffer 'completions)))
