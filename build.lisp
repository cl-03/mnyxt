;;;; build.lisp - Build script for mnyxt on Windows
;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

;; This script compiles mnyxt into a standalone executable

;; First, ensure Quicklisp is loaded
(let ((ql-setup (merge-pathnames "quicklisp/setup.lisp"
                                 (user-homedir-pathname))))
  (when (probe-file ql-setup)
    (load ql-setup)))

;; Load ASDF system registry
(asdf:initialize-source-registry
 '(:source-registry
   (:tree #p"D:/LISP/mnyxt/")
   :inherit-configuration))

;; Load the system
(format t "~&[BUILD] Loading mnyxt system...~%")
(handler-case
    (asdf:load-system :mnyxt)
  (error (e)
    (format t "~&[ERROR] Failed to load mnyxt: ~a~%" e)
    (format t "~&Please ensure all dependencies are installed:~%")
    (format t "  run: install-deps.bat~%")
    (finish-output)
    (sb-ext:quit :unix-status 1)))

;; Create output directory
(let ((output-dir #p"D:/LISP/mnyxt/build/"))
  (ensure-directories-exist output-dir)

  ;; Build executable using SBCL
  (format t "~&[BUILD] Compiling executable...~%")
  (finish-output)

  ;; Use save-lisp-and-die to create standalone executable
  (sb-ext:save-lisp-and-die
   (namestring (merge-pathnames "mnyxt.exe" output-dir))
   :toplevel #'(lambda ()
                 (mnyxt:main))
   :executable t
   :save-runtime-options t)

  (format t "~&[BUILD] Executable created: ~amnyxt.exe~%" output-dir))

(format t "~&[BUILD] Build completed successfully!~%")
(finish-output)
