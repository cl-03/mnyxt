;;;; dom.lisp - DOM manipulation for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:mnyxt)

;;; ============================================================================
;;; DOM node class
;;; ============================================================================

(define-class dom-node ()
  ((node-type
    :element
    :type (member :element :text :comment :cdata :attribute :document)
    :documentation "Type of the DOM node.")
   (node-name
    nil
    :type (or string null)
    :documentation "Name of the node (tag name for elements).")
   (node-value
    nil
    :documentation "Value of the node (text content for text nodes).")
   (attributes
    (make-hash-table :test #'equal)
    :type hash-table
    :documentation "Hash table of attribute name to value.")
   (children
    nil
    :type (list-of dom-node)
    :documentation "List of child nodes.")
   (parent
    nil
    :type (or null dom-node)
    :documentation "Parent node.")
   (id
    nil
    :type (or null string)
    :documentation "Element ID attribute.")
   (class-names
    nil
    :type (list-of string)
    :documentation "List of CSS class names."))
  (:export-class-name-p t)
  (:export-accessor-names-p t)
  (:documentation "A DOM node representing an HTML element."))

(defmethod print-object ((node dom-node) stream)
  "Print DOM node representation."
  (print-unreadable-object (node stream :type t)
    (format stream "~a ~a"
            (slot-value node 'node-type)
            (or (slot-value node 'node-name) "(unnamed)"))))

;;; ============================================================================
;;; DOM node creation
;;; ============================================================================

(export-always 'make-element)
(defun make-element (tag-name &rest attributes)
  "Create a new DOM element with TAG-NAME and ATTRIBUTES.
ATTRIBUTES is a plist of attribute name/value pairs."
  (let ((node (make-instance 'dom-node
                             :node-type :element
                             :node-name (string-upcase tag-name))))
    ;; Set attributes
    (loop for (key value) on attributes by #'cddo
          do (setf (gethash (string-downcase key)
                            (slot-value node 'attributes))
                   value))
    ;; Extract id and class
    (let ((id (gethash "id" (slot-value node 'attributes)))
          (class (gethash "class" (slot-value node 'attributes))))
      (when id
        (setf (slot-value node 'id) id))
      (when class
        (setf (slot-value node 'class-names)
              (str:split " " class :omit-nulls t))))
    node))

(export-always 'make-text-node)
(defun make-text-node (text)
  "Create a new DOM text node with TEXT."
  (make-instance 'dom-node
                 :node-type :text
                 :node-value text))

(export-always 'make-comment-node)
(defun make-comment-node (text)
  "Create a new DOM comment node with TEXT."
  (make-instance 'dom-node
                 :node-type :comment
                 :node-value text))

(export-always 'make-document)
(defun make-document ()
  "Create a new DOM document node."
  (make-instance 'dom-node
                 :node-type :document
                 :node-name "#document"))

;;; ============================================================================
;;; DOM tree manipulation
;;; ============================================================================

(export-always 'append-child)
(defun append-child (parent child)
  "Append CHILD to PARENT's children."
  (push child (slot-value parent 'children))
  (setf (slot-value child 'parent) parent)
  child)

(export-always 'prepend-child)
(defun prepend-child (parent child)
  "Prepend CHILD to PARENT's children."
  (setf (slot-value parent 'children)
        (nconc (list child) (slot-value parent 'children)))
  (setf (slot-value child 'parent) parent)
  child)

(export-always 'insert-before)
(defun insert-before (parent new-child reference-child)
  "Insert NEW-CHILD before REFERENCE-CHILD in PARENT's children."
  (let ((children (slot-value parent 'children)))
    (let ((pos (position reference-child children)))
      (when pos
        (setf (slot-value parent 'children)
              (append (subseq children 0 pos)
                      (list new-child)
                      (subseq children pos))))))
  (setf (slot-value new-child 'parent) parent)
  new-child)

(export-always 'insert-after)
(defun insert-after (parent new-child reference-child)
  "Insert NEW-CHILD after REFERENCE-CHILD in PARENT's children."
  (let ((children (slot-value parent 'children)))
    (let ((pos (position reference-child children)))
      (when pos
        (setf (slot-value parent 'children)
              (append (subseq children 0 (1+ pos))
                      (list new-child)
                      (subseq children (1+ pos)))))))
  (setf (slot-value new-child 'parent) parent)
  new-child)

(export-always 'remove-child)
(defun remove-child (parent child)
  "Remove CHILD from PARENT's children."
  (setf (slot-value parent 'children)
        (remove child (slot-value parent 'children)))
  (setf (slot-value child 'parent) nil)
  child)

(export-always 'replace-child)
(defun replace-child (parent new-child old-child)
  "Replace OLD-CHILD with NEW-CHILD in PARENT's children."
  (let ((children (slot-value parent 'children)))
    (let ((pos (position old-child children)))
      (when pos
        (setf (aref children pos) new-child)
        (setf (slot-value new-child 'parent) parent)
        (setf (slot-value old-child 'parent) nil))))
  new-child)

;;; ============================================================================
;;; DOM attribute manipulation
;;; ============================================================================

(export-always 'get-attribute)
(defun get-attribute (node name)
  "Get attribute NAME from NODE."
  (gethash (string-downcase name) (slot-value node 'attributes)))

(export-always 'set-attribute)
(defun set-attribute (node name value)
  "Set attribute NAME to VALUE on NODE."
  (setf (gethash (string-downcase name) (slot-value node 'attributes)) value)
  ;; Update special attributes
  (cond
    ((string= (string-downcase name) "id")
     (setf (slot-value node 'id) value))
    ((string= (string-downcase name) "class")
     (setf (slot-value node 'class-names)
           (str:split " " value :omit-nulls t))))
  value)

(export-always 'remove-attribute)
(defun remove-attribute (node name)
  "Remove attribute NAME from NODE."
  (remhash (string-downcase name) (slot-value node 'attributes)))

(export-always 'has-attribute-p)
(defun has-attribute-p (node name)
  "Return T if NODE has attribute NAME."
  (nth-value 1 (gethash (string-downcase name)
                        (slot-value node 'attributes))))

(export-always 'list-attributes)
(defun list-attributes (node)
  "Return a list of all attributes on NODE."
  (let ((attrs nil))
    (maphash (lambda (name value)
               (push (cons name value) attrs))
             (slot-value node 'attributes))
    attrs))

;;; ============================================================================
;;; DOM class manipulation
;;; ============================================================================

(export-always 'add-class)
(defun add-class (node class-name)
  "Add CLASS-NAME to NODE's classes."
  (let ((classes (slot-value node 'class-names)))
    (unless (member class-name classes :test #'string=)
      (push class-name classes)
      (setf (slot-value node 'class-names) classes)
      ;; Update class attribute
      (set-attribute node "class" (format nil "~{~a~^ ~}" classes)))))

(export-always 'remove-class)
(defun remove-class (node class-name)
  "Remove CLASS-NAME from NODE's classes."
  (let ((classes (slot-value node 'class-names)))
    (when (member class-name classes :test #'string=)
      (setf classes (remove class-name classes :test #'string=))
      (setf (slot-value node 'class-names) classes)
      ;; Update class attribute
      (set-attribute node "class" (format nil "~{~a~^ ~}" classes)))))

(export-always 'toggle-class)
(defun toggle-class (node class-name)
  "Toggle CLASS-NAME on NODE."
  (if (member class-name (slot-value node 'class-names) :test #'string=)
      (remove-class node class-name)
      (add-class node class-name)))

(export-always 'has-class-p)
(defun has-class-p (node class-name)
  "Return T if NODE has CLASS-NAME."
  (member class-name (slot-value node 'class-names) :test #'string=))

;;; ============================================================================
;;; DOM traversal
;;; ============================================================================

(export-always 'get-element-by-id)
(defun get-element-by-id (node id)
  "Find element with ID in NODE's subtree."
  (cond
    ((string= (slot-value node 'id) id) node)
    (t
     (dolist (child (slot-value node 'children))
       (let ((result (get-element-by-id child id)))
         (when result
           (return result)))))))

(export-always 'get-elements-by-class-name)
(defun get-elements-by-class-name (node class-name)
  "Find all elements with CLASS-NAME in NODE's subtree."
  (let ((results nil))
    (labels ((traverse (n)
               (when (has-class-p n class-name)
                 (push n results))
               (dolist (child (slot-value n 'children))
                 (traverse child))))
      (traverse node))
    (nreverse results)))

(export-always 'get-elements-by-tag-name)
(defun get-elements-by-tag-name (node tag-name)
  "Find all elements with TAG-NAME in NODE's subtree."
  (let ((results nil)
        (tag-upper (string-upcase tag-name)))
    (labels ((traverse (n)
               (when (and (eq (slot-value n 'node-type) :element)
                          (string= (slot-value n 'node-name) tag-upper))
                 (push n results))
               (dolist (child (slot-value n 'children))
                 (traverse child))))
      (traverse node))
    (nreverse results)))

(export-always 'query-selector)
(defun query-selector (node selector)
  "Find the first element matching CSS SELECTOR in NODE's subtree.
Simple implementation supporting: tag, .class, #id"
  (cond
    ;; ID selector
    ((char= (char selector 0) #\#)
     (get-element-by-id node (subseq selector 1)))
    ;; Class selector
    ((char= (char selector 0) #\.)
     (let ((results (get-elements-by-class-name node (subseq selector 1))))
       (first results)))
    ;; Tag selector
    (t
     (let ((results (get-elements-by-tag-name node selector)))
       (first results)))))

(export-always 'query-selector-all)
(defun query-selector-all (node selector)
  "Find all elements matching CSS SELECTOR in NODE's subtree.
Simple implementation supporting: tag, .class, #id"
  (cond
    ;; ID selector
    ((char= (char selector 0) #\#)
     (let ((result (get-element-by-id node (subseq selector 1))))
       (if result (list result) nil)))
    ;; Class selector
    ((char= (char selector 0) #\.)
     (get-elements-by-class-name node (subseq selector 1)))
    ;; Tag selector
    (t
     (get-elements-by-tag-name node selector))))

;;; ============================================================================
;;; DOM text content
;;; ============================================================================

(export-always 'get-text-content)
(defun get-text-content (node)
  "Get the text content of NODE and its descendants."
  (case (slot-value node 'node-type)
    (:text (slot-value node 'node-value))
    (:comment "")
    (otherwise
     (with-output-to-string (stream)
       (dolist (child (slot-value node 'children))
         (write-string (get-text-content child) stream))))))

(export-always 'set-text-content)
(defun set-text-content (node text)
  "Set the text content of NODE."
  (case (slot-value node 'node-type)
    (:text
     (setf (slot-value node 'node-value) text))
    (otherwise
     ;; Remove all children and add a single text node
     (setf (slot-value node 'children) nil)
     (append-child node (make-text-node text)))))

;;; ============================================================================
;;; HTML rendering
;;; ============================================================================

(export-always 'render-html)
(defun render-html (node)
  "Render NODE as HTML string."
  (with-output-to-string (stream)
    (render-html-stream node stream)))

(defun render-html-stream (node stream)
  "Render NODE to STREAM."
  (case (slot-value node 'node-type)
    (:document
     (dolist (child (slot-value node 'children))
       (render-html-stream child stream)))
    (:element
     (let ((name (slot-value node 'node-name))
           (attrs (slot-value node 'attributes))
           (children (slot-value node 'children)))
       (write-char #\< stream)
       (write-string name stream)
       ;; Attributes
       (maphash (lambda (name value)
                  (format stream " ~a=\"~a\"" name
                          (escape-html-attribute value))
                  (declare (ignore name value)))
                attrs)
       (if children
           (progn
             (write-char #\> stream)
             (dolist (child children)
               (render-html-stream child stream))
             (format stream "</~a>" name))
           (write-string "/>" stream))))
    (:text
     (write-string (escape-html-text (slot-value node 'node-value)) stream))
    (:comment
     (format stream "<!--~a-->" (slot-value node 'node-value)))))

(defun escape-html-text (text)
  "Escape text for HTML."
  (str:replace-all "&" "&amp;"
                   (str:replace-all "<" "&lt;"
                                    (str:replace-all ">" "&gt;"
                                                     (str:replace-all "\"" "&quot;"
                                                                      text)))))

(defun escape-html-attribute (value)
  "Escape attribute value for HTML."
  (escape-html-text value))

;;; ============================================================================
;;; DOM parsing (simple HTML parser)
;;; ============================================================================

(export-always 'parse-html)
(defun parse-html (html-string)
  "Parse HTML-STRING and return a DOM tree.
This is a simple parser - for production use, use a full HTML parser."
  (let ((document (make-document))
        (stack (list document))
        (pos 0)
        (len (length html-string)))
    (declare (type fixnum pos len))

    (labels ((peek ()
               (when (< pos len)
                 (char html-string pos)))
             (advance ()
               (when (< pos len)
                 (prog1 (char html-string pos)
                   (incf pos))))
             (skip-whitespace ()
               (loop while (and (< pos len)
                                (member (peek) '(#\Space #\Tab #\Newline #\Return)))
               do (advance)))
             (parse-tag-name ()
               (with-output-to-string (stream)
                 (loop while (and (< pos len)
                                  (alphanumeric-p (peek)))
                       do (write-char (advance) stream))))
             (parse-attribute-name ()
               (with-output-to-string (stream)
                 (loop while (and (< pos len)
                                  (or (alphanumeric-p (peek))
                                      (member (peek) '(#\- #\_))))
                       do (write-char (advance) stream))))
             (parse-attribute-value ()
               (skip-whitespace)
               (when (char= (peek) #\=)
                 (advance)
                 (skip-whitespace)
                 (let ((quote (advance)))
                   (if (member quote '(#\" #\'))
                       (with-output-to-string (stream)
                         (loop while (and (< pos len)
                                          (not (char= (peek) quote)))
                               do (write-char (advance) stream)))
                       ;; Unquoted value
                       (with-output-to-string (stream)
                         (loop while (and (< pos len)
                                          (not (member (peek) '(#\Space #\> #\/))))
                               do (write-char (advance) stream)))))))
             (parse-attributes ()
               (let ((attrs nil))
                 (loop
                   (skip-whitespace)
                   (when (or (null (peek)) (char= (peek) #\>) (char= (peek) #\/))
                     (return))
                   (let ((name (parse-attribute-name)))
                     (unless (string-empty-p name)
                       (let ((value (parse-attribute-value)))
                         (push (cons name (or value "")) attrs)))))
                 (nreverse attrs)))
             (parse-element ()
               (skip-whitespace)
               (when (char= (peek) #\<)
                 (advance)
                 (cond
                   ;; Comment
                   ((and (char= (peek) #\!)
                         (< (1+ pos) len)
                         (char= (char html-string (1+ pos)) #\-))
                    (advance) (advance) (advance)
                    (let ((start pos))
                      (loop while (and (< pos len)
                                       (not (and (>= (- pos start) 3)
                                                 (string= (subseq html-string (- pos 3) pos) "-->"))))
                            do (advance))
                      (incf pos 3)
                      (let ((comment (make-comment-node
                                      (subseq html-string start (- pos 3)))))
                        (append-child (first stack) comment))))
                   ;; DOCTYPE
                   ((and (char= (peek) #\!)
                         (< (1+ pos) len)
                         (char-equal (char html-string (1+ pos)) #\D))
                    (loop while (and (< pos len) (not (char= (peek) #\>)))
                          do (advance))
                    (advance))
                   ;; Closing tag
                   ((char= (peek) #\/)
                    (advance)
                    (let ((name (parse-tag-name)))
                      (loop while (and (< pos len) (not (char= (peek) #\>)))
                            do (advance))
                      (advance)
                      ;; Pop stack
                      (when (and (> (length stack) 1)
                                 (string= (slot-value (second stack) 'node-name)
                                          name))
                        (pop stack))))
                   ;; Opening tag
                   (t
                    (let* ((name (parse-tag-name))
                           (attrs (parse-attributes))
                           (self-closing (or (char= (peek) #\/)
                                             (member name '("br" "hr" "img" "input"
                                                            "meta" "link" "area"
                                                            "base" "col" "embed"
                                                            "param" "source" "track"
                                                            "wbr")
                                                     :test #'string-equal))))
                      (when (char= (peek) #\>)
                        (advance))
                      (unless (string-empty-p name)
                        (let ((element (apply #'make-element name
                                              (loop for (k . v) in attrs
                                                    nconc (list (intern (string-upcase k)) v)))))
                          (append-child (first stack) element)
                          (unless (or self-closing
                                      (char= #\/ (char html-string (- pos 2))))
                            (push element stack))))))))))
             (parse-text ()
               (let ((start pos))
                 (loop while (and (< pos len) (not (char= (peek) #\<)))
                       do (advance))
                 (when (> pos start)
                   (let ((text (subseq html-string start pos)))
                     (unless (every #'whitespacep text)
                       (append-child (first stack) (make-text-node text))))))))
      ;; Main parsing loop
      (loop while (< pos len)
            do (if (char= (peek) #\<)
                   (parse-element)
                   (parse-text))))
    document))

;;; ============================================================================
;;; Buffer-DOM integration
;;; ============================================================================

(export-always 'buffer-dom)
(defun buffer-dom (buffer)
  "Get the DOM tree for BUFFER.
In a full implementation, this would get the DOM from the renderer."
  (declare (ignore buffer))
  ;; Stub - returns a simple document
  (let ((doc (make-document)))
    (append-child doc (make-element "html"))
    doc))

(export-always 'buffer-query-selector)
(defun buffer-query-selector (buffer selector)
  "Find the first element matching SELECTOR in BUFFER's DOM."
  (query-selector (buffer-dom buffer) selector))

(export-always 'buffer-query-selector-all)
(defun buffer-query-selector-all (buffer selector)
  "Find all elements matching SELECTOR in BUFFER's DOM."
  (query-selector-all (buffer-dom buffer) selector))

(export-always 'buffer-evaluate-js)
(defun buffer-evaluate-js (buffer javascript &key callback)
  "Execute JAVASCRIPT in BUFFER and return result via CALLBACK."
  (ffi-buffer-evaluate-js buffer javascript :callback callback))
