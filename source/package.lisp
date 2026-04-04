;;;; package.lisp - Main package definition for mnyxt

;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause
;;;;
;;;; Modified for mnyxt project

(uiop:define-package #:mnyxt
  (:documentation "Main package for mnyxt browser.
Mnyxt is a minimal Nyxt-like browser built from scratch, applying the
architecture and design patterns learned from analyzing Nyxt's source code.")
  (:use #:common-lisp
        #:alexandria
        #:serapeum)
  ;; Re-export commonly used libraries
  (:export-from #:hooks)
  (:export-from #:calispel)
  (:export-from #:quri)
  (:export-from #:str)
  (:export-from #:log)
  (:export-from #:local-time)
  ;; Re-export from utilities
  (:export-from #:mnyxt/utilities)
  ;; Export our own symbols
  (:export
   ;; Core classes
   #:*browser*
   #:browser
   #:buffer
   #:window
   #:mode
   #:command
   #:status-buffer
   #:message-buffer

   ;; Global state
   #:*headless-p*
   #:*run-from-repl-p*
   #:*options*

   ;; Current object accessors
   #:current-buffer
   #:current-window
   #:current-prompt-buffer

   ;; Configuration
   #:define-configuration

   ;; Mode system
   #:define-mode
   #:enable-modes*
   #:disable-modes*
   #:find-submode

   ;; Command system
   #:define-command
   #:define-command-global
   #:run-command
   #:run-async

   ;; Hook system
   #:define-hook-type
   #:run-hook

   ;; Prompt buffer
   #:prompt
   #:prompt1
   #:with-prompt-buffer

   ;; Buffer operations
   #:make-buffer
   #:delete-buffer
   #:buffer-list
   #:url
   #:title
   #:load-url

   ;; Window operations
   #:make-window
   #:delete-window
   #:window-list

   ;; User files
   #:config-file
   #:auto-config-file
   #:data-dir

   ;; Theme
   #:theme
   #:*theme*
   #:define-theme

   ;; Renderer interface
   #:ffi-buffer-load
   #:ffi-buffer-delete
   #:ffi-window-set-buffer
   #:ffi-window-delete
   #:ffi-initialize

   ;; History
   #:history-entry
   #:history-entries
   #:add-history

   ;; DOM
   #:document-model
   #:evaluate-javascript

   ;; Utilities
   #:echo
   #:echo-info
   #:echo-warning
   #:echo-error
   #:with-current-buffer
   #:with-current-window))
