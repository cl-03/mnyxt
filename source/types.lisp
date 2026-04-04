;;;; types.lisp - Type definitions for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; Type definitions
;;; ============================================================================

(deftype string-designator ()
  "A string or symbol that can be converted to a string."
  '(or string symbol))

(deftype function-designator ()
  "A function or symbol that names a function."
  '(or function symbol))

(deftype list-of (type)
  "A list where all elements are of TYPE."
  `(cons ,type (or null (list-of ,type))))

(deftype maybe (type)
  "TYPE or NIL."
  `(or null ,type))

(deftype unsigned-byte ()
  "An unsigned byte (8-bit)."
  '(integer 0 255))

(deftype property-list ()
  "A property list (plist)."
  'list)

(deftype alist ()
  "An association list."
  'list)

(deftype hash-table ()
  "A hash table."
  'hash-table)

;;; URL types
(deftype url-designator ()
  "A string, symbol, or URI that can be converted to a URL."
  '(or string symbol quri:uri pathname))

;;; ============================================================================
;;; Type predicates
;;; ============================================================================

(defun url-empty-p (url)
  "Return T if URL is empty or invalid."
  (or (null url)
      (string-empty-p (if (quri:uri-p url)
                          (quri:render-uri url)
                          (princ-to-string url)))))

(defun valid-url-p (url)
  "Return T if URL is a valid URI string."
  (handler-case
      (progn
        (quri:uri url)
        t)
    (quri:uri-error nil)))

;;; ============================================================================
;;; coerce utilities
;;; ============================================================================

(defun coerce-to-url (url-designator)
  "Coerce URL-DESIGNATOR to a QURI:URI object."
  (etypecase url-designator
    (quri:uri url-designator)
    (string (quri:uri url-designator))
    (symbol (quri:uri (symbol-name url-designator)))
    (pathname (quri.uri.file:make-uri-file :path url-designator))))

(defun render-url (url)
  "Render URL to a display string."
  (if (quri:uri-p url)
      (quri:render-uri url)
      (princ-to-string url)))
