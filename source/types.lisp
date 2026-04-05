;;;; types.lisp - Type definitions for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Type definitions
;;; ============================================================================

;; Note: STRING-DESIGNATOR is available from ALEXANDRIA
;; Note: HASH-TABLE, ALIST are built-in Common Lisp types

(deftype function-designator ()
  "A function or symbol that names a function."
  '(or function symbol))

(deftype list-of (type)
  "A list where all elements are of TYPE."
  (declare (ignore type))
  'list)

(deftype maybe (type)
  "TYPE or NIL."
  `(or null ,type))

(deftype property-list ()
  "A property list (plist)."
  'list)

;;; ============================================================================
;;; URL types and predicates
;;; ============================================================================

(deftype url-designator ()
  "A string, symbol, or URI that can be converted to a URL."
  '(or string symbol uri pathname))

;;; ============================================================================
;;; Type predicates
;;; ============================================================================

(defun url-empty-p (url)
  "Return T if URL is empty or invalid."
  (or (null url)
      (let ((str (if (uri-p url)
                     (render-uri url)
                     (princ-to-string url))))
        (or (null str) (string= str "")))))

(defun valid-url-p (url)
  "Return T if URL is a valid URI string."
  (handler-case
      (progn
        (uri url)
        t)
    (uri-error () nil)))

;;; ============================================================================
;;; coerce utilities
;;; ============================================================================

(defun coerce-to-url (url-designator)
  "Coerce URL-DESIGNATOR to a QURI:URI object."
  (etypecase url-designator
    (uri url-designator)
    (string (uri url-designator))
    (symbol (uri (symbol-name url-designator)))
    (pathname (quri.uri.file:make-uri-file :path url-designator))))

(defun render-url (url)
  "Render URL to a display string."
  (if (uri-p url)
      (render-uri url)
      (princ-to-string url)))
