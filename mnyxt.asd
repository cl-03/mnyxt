;;;; mnyxt.asd - ASDF system definition for mnyxt browser

(asdf:defsystem #:mnyxt
  :version "0.1.0"
  :author "Your Name"
  :license "BSD-3-Clause"
  :description "A minimal Nyxt-like browser built from scratch"
  :depends-on (#:alexandria
               #:serapeum
               #:closer-mop
               #:bordeaux-threads
               #:calispel
               #:quri
               #:str
               #:log
               #:local-time
               #:cl+ssl
               #:dexador
               #:jonathan
               #:cl-webkit
               #:cl-webkit-web-extension
               #:gtk
               #:gdk
               #:glib
               #:gobject
               #:cairo
               #:pango
               #:gdk-pixbuf
               #:spinneret
               #:clss
               #:plump
               #:lquery
               #:hooks
               #:lparallel
               #:trivial-types
               #:fset
               #:containers
               #:symbol-designators
               #:function-designators
               #:uiop
               #:asdf)
  :serial t
  :pathname "source/"
  :components
  ((:file "package")
   (:file "utilities")
   (:file "types")
   (:file "conditions")
   (:file "concurrency")
   (:file "time")
   (:file "configuration")
   (:file "user-files")
   (:file "files")
   (:file "theme")
   (:file "renderer")
   (:file "buffer")
   (:file "window")
   (:file "browser")
   (:file "mode")
   (:file "command")
   (:file "input")
   (:file "keyscheme")
   (:file "hook")
   (:file "prompter")
   (:file "prompt-buffer")
   (:file "status")
   (:file "message")
   (:file "history")
   (:file "dom")
   (:file "start")))
