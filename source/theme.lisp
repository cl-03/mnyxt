;;;; theme.lisp - Theme system for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Theme class
;;; ============================================================================

(define-class theme ()
  ((name
    nil
    :type symbol
    :documentation "Name of the theme.")
   (colors
    (make-hash-table :test #'equal)
    :type hash-table
    :documentation "Hash table of color name to color value.")
   (fonts
    (make-hash-table :test #'equal)
    :type hash-table
    :documentation "Hash table of font name to font specification."))
  (:export-class-name-p t)
  (:export-accessor-names-p t)
  (:documentation "A theme containing color and font definitions."))

;;; ============================================================================
;;; Global theme registry
;;; ============================================================================

(defvar *theme-registry* (make-hash-table :test #'eq)
  "Registry of all themes, keyed by theme name symbol.")

(defvar *current-theme* nil
  "The currently active theme.")

(export-always '*current-theme*)

;;; ============================================================================
;;; Define theme macro
;;; ============================================================================

(export-always 'define-theme)
(defmacro define-theme (name bindings &rest body)
  "Define a new theme with NAME and color/font bindings.

SYNTAX:
  (define-theme +theme-name+
    ((color-name-1 \"#hex-value\")
     (color-name-2 \"#hex-value\")
     ...)
    [documentation-string])

BINDINGS:
Each binding is a list of (name value) where:
- name is a symbol representing the color/font name
- value is a string representing the color value (hex, rgb, etc.)

Example:
  (define-theme +default-theme+
    ((background-color \"#ffffff\")
     (on-background-color \"#000000\")
     (primary-color \"#007acc\")
     (secondary-color \"#6c757d\")
     (error-color \"#dc3545\")
     (warning-color \"#ffc107\")
     (success-color \"#28a745\")
     (info-color \"#17a2b8\")
     (border-color \"#dee2e6\")
     (highlight-color \"#007acc\")
     (selection-color \"#b3d7ff\")
     (link-color \"#007acc\")
     (visited-link-color \"#551a8b\")
     (font-family \"sans-serif\")
     (font-size \"14px\")
     (monospace-font \"monospace\"))
    \"Default light theme.\")"
  (let ((docstring nil)
        (color-bindings nil)
        (font-bindings nil))
    ;; Check if body contains a docstring
    (when (and body (stringp (car body)))
      (setf docstring (pop body)))
    ;; Separate color and font bindings
    (dolist (binding bindings)
      (let ((name (first binding))
            (value (second binding)))
        (if (and (symbolp name)
                 (search "font" (symbol-name name) :test #'char-equal))
            (push `(setf (gethash ,(symbol-name name)
                                  (slot-value theme 'fonts))
                         ,value)
                  font-bindings)
            (push `(setf (gethash ,(symbol-name name)
                                  (slot-value theme 'colors))
                         ,value)
                  color-bindings))))
    `(progn
       ;; Create theme instance
       (defparameter ,name
         (let ((theme (make-instance 'theme :name ',name)))
           ,@color-bindings
           ,@font-bindings
           theme))
       ;; Register the theme
       (setf (gethash ',name *theme-registry*) ,name)
       ,@(when docstring
           `((setf (documentation ',name 'variable) ,docstring)))
       ',name)))

;;; ============================================================================
;;; Theme accessors
;;; ============================================================================

(export-always 'get-color)
(defun get-color (name &optional (theme *current-theme*))
  "Get color value by NAME from THEME.
Returns NIL if the color is not found."
  (when theme
    (gethash (string name) (slot-value theme 'colors))))

(export-always 'get-font)
(defun get-font (name &optional (theme *current-theme*))
  "Get font specification by NAME from THEME.
Returns NIL if the font is not found."
  (when theme
    (gethash (string name) (slot-value theme 'fonts))))

(export-always 'set-color)
(defun set-color (name value &optional (theme *current-theme*))
  "Set color NAME to VALUE in THEME."
  (when theme
    (setf (gethash (string name) (slot-value theme 'colors)) value)))

(export-always 'set-font)
(defun set-font (name value &optional (theme *current-theme*))
  "Set font NAME to VALUE in THEME."
  (when theme
    (setf (gethash (string name) (slot-value theme 'fonts)) value)))

(export-always 'list-colors)
(defun list-colors (&optional (theme *current-theme*))
  "Return a list of all color names and values in THEME."
  (when theme
    (let ((colors nil))
      (maphash (lambda (name value)
                 (push (cons name value) colors))
               (slot-value theme 'colors))
      colors)))

(export-always 'list-fonts)
(defun list-fonts (&optional (theme *current-theme*))
  "Return a list of all font names and values in THEME."
  (when theme
    (let ((fonts nil))
      (maphash (lambda (name value)
                 (push (cons name value) fonts))
               (slot-value theme 'fonts))
      fonts)))

;;; ============================================================================
;;; Theme management
;;; ============================================================================

(export-always 'register-theme)
(defun register-theme (theme)
  "Register THEME in the global registry."
  (setf (gethash (slot-value theme 'name) *theme-registry*) theme)
  theme)

(export-always 'find-theme)
(defun find-theme (name)
  "Find theme by NAME (symbol or string)."
  (let ((name (if (stringp name) (intern (string-upcase name)) name)))
    (gethash name *theme-registry*)))

(export-always 'list-themes)
(defun list-themes ()
  "Return a list of all registered themes."
  (alexandria:hash-table-values *theme-registry*))

(export-always 'set-current-theme)
(defun set-current-theme (theme)
  "Set the current theme to THEME.
THEME can be a theme instance or a theme name symbol."
  (let ((theme (if (theme-p theme)
                   theme
                   (find-theme theme))))
    (when theme
      (setf *current-theme* theme)
      ;; Apply theme to GTK
      (apply-theme-gtk theme))))

(export-always 'apply-theme-gtk)
(defun apply-theme-gtk (theme)
  "Apply THEME to GTK widgets.
This is a stub that will be implemented by the renderer."
  (declare (ignore theme))
  ;; In a full implementation, this would generate CSS and apply it
  (format t "~&[THEME] Applying theme: ~a~%" (slot-value theme 'name))
  (format t "  Colors: ~a~%" (length (list-colors theme)))
  (format t "  Fonts: ~a~%" (length (list-fonts theme))))

;;; ============================================================================
;;; Default themes
;;; ============================================================================

(define-theme +default-theme+
  ((background-color "#ffffff")
   (on-background-color "#000000")
   (primary-color "#007acc")
   (secondary-color "#6c757d")
   (error-color "#dc3545")
   (warning-color "#ffc107")
   (success-color "#28a745")
   (info-color "#17a2b8")
   (border-color "#dee2e6")
   (highlight-color "#007acc")
   (selection-color "#b3d7ff")
   (link-color "#007acc")
   (visited-link-color "#551a8b")
   (font-family "sans-serif")
   (font-size "14px")
   (monospace-font-family "monospace")
   (monospace-font-size "13px"))
  "Default light theme.")

(define-theme +dark-theme+
  ((background-color "#1a1a1a")
   (on-background-color "#ffffff")
   (primary-color "#4da6ff")
   (secondary-color "#adb5bd")
   (error-color "#ff6b6b")
   (warning-color "#ffd93d")
   (success-color "#6bc96b")
   (info-color "#4db8e8")
   (border-color "#444444")
   (highlight-color "#4da6ff")
   (selection-color "#1a4a6e")
   (link-color "#4da6ff")
   (visited-link-color "#b388ff")
   (font-family "sans-serif")
   (font-size "14px")
   (monospace-font-family "monospace")
   (monospace-font-size "13px"))
  "Dark theme.")

(define-theme +minimal-theme+
  ((background-color "#ffffff")
   (on-background-color "#000000")
   (primary-color "#000000")
   (secondary-color "#666666")
   (error-color "#ff0000")
   (warning-color "#ff8800")
   (success-color "#00aa00")
   (info-color "#0088aa")
   (border-color "#cccccc")
   (highlight-color "#000000")
   (selection-color "#dddddd")
   (link-color "#0000ee")
   (visited-link-color "#551a8b")
   (font-family "sans-serif")
   (font-size "12px")
   (monospace-font-family "monospace")
   (monospace-font-size "12px"))
  "Minimal high-contrast theme.")

;;; ============================================================================
;;; CSS generation
;;; ============================================================================

(export-always 'generate-css)
(defun generate-css (&optional (theme *current-theme*))
  "Generate CSS string from THEME."
  (unless theme
    (return-from generate-css ""))
  (with-output-to-string (stream)
    (format stream "/* Theme: ~a */~%" (slot-value theme 'name))
    (format stream ":root {~%")
    ;; Colors
    (maphash (lambda (name value)
               (format stream "  --~a: ~a;~%"
                       (string-downcase name)
                       value))
             (slot-value theme 'colors))
    (format stream "}~%~%")
    ;; Fonts
    (maphash (lambda (name value)
               (format stream "  --~a: ~a;~%"
                       (string-downcase name)
                       value))
             (slot-value theme 'fonts))
    (format stream "}~%")))

;;; ============================================================================
;;; Theme utilities
;;; ============================================================================

(export-always 'color-blend)
(defun color-blend (color1 color2 alpha)
  "Blend COLOR1 and COLOR2 with ALPHA (0.0-1.0).
Colors should be in #RRGGBB format."
  (labels ((hex-to-rgb (hex)
             (when (and (stringp hex)
                        (char= (char hex 0) #\#)
                        (= (length hex) 7))
               (let ((r (parse-integer (subseq hex 1 3) :radix 16))
                     (g (parse-integer (subseq hex 3 5) :radix 16))
                     (b (parse-integer (subseq hex 5 7) :radix 16)))
                 (values r g b))))
           (rgb-to-hex (r g b)
             (format nil "#~2,'0x~2,'0x~2,'0x" r g b)))
    (multiple-value-bind (r1 g1 b1) (hex-to-rgb color1)
      (multiple-value-bind (r2 g2 b2) (hex-to-rgb color2)
        (when (and r1 g1 b1 r2 g2 b2)
          (let ((r (round (+ (* r1 alpha) (* r2 (- 1 alpha)))))
                (g (round (+ (* g1 alpha) (* g2 (- 1 alpha)))))
                (b (round (+ (* b1 alpha) (* b2 (- 1 alpha))))))
            (rgb-to-hex r g b)))))))
