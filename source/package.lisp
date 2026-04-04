;;;; package.lisp - Main package definition for mnyxt
;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(in-package #:cl)

(defpackage #:mnyxt
  (:documentation "Main package for mnyxt browser.
Mnyxt is a minimal Nyxt-like browser built from scratch, applying the
architecture and design patterns learned from analyzing Nyxt's source code.")
  (:use #:common-lisp
        #:alexandria)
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
   #:prompt-buffer
   #:history-entry
   #:theme
   #:data-file
   #:dom-node
   #:download
   #:bookmark
   #:input-context
   #:keyscheme
   #:hook
   #:handler

   ;; Global state
   #:*headless-p*
   #:*run-from-repl-p*
   #:*options*
   #:*current-theme*
   #:*current-buffer*
   #:*current-window*
   #:*browser*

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
   #:enabled-modes
   #:mode-enabled-p
   #:base-mode

   ;; Command system
   #:define-command
   #:execute-command
   #:register-command
   #:find-command
   #:list-commands
   #:commandp

   ;; Hook system
   #:define-hook-type
   #:run-hook
   #:add-hook
   #:remove-hook
   #:make-handler
   #:make-hook
   #:enable-handler
   #:disable-handler
   #:run-hook-until-failure
   #:run-hook-until-success

   ;; Prompt buffer
   #:prompt
   #:make-prompt-buffer
   #:show-prompt-buffer
   #:hide-prompt-buffer
   #:prompt-buffer-input
   #:prompt-buffer-complete-input
   #:prompt-buffer-abort

   ;; Buffer operations
   #:make-buffer
   #:delete-buffer
   #:buffer-list
   #:url
   #:title
   #:load-url
   #:reload-buffer
   #:switch-to-buffer
   #:history-backwards
   #:history-forwards

   ;; Window operations
   #:make-window
   #:window-make
   #:delete-window
   #:delete-current-window
   #:window-list
   #:toggle-fullscreen
   #:toggle-maximize

   ;; Browser operations
   #:make-browser
   #:quit
   #:focus-window
   #:focus-buffer
   #:list-buffers
   #:list-windows

   ;; User files
   #:*config-file*
   #:*auto-config-file*
   #:*user-data-dir*
   #:*user-config-dir*
   #:*user-cache-dir*
   #:ensure-directories
   #:file-exists-p
   #:read-file-content
   #:write-file-content

   ;; Theme
   #:define-theme
   #:get-color
   #:set-color
   #:get-font
   #:set-font
   #:set-current-theme
   #:list-colors
   #:list-fonts
   #:generate-css
   #:*default-theme*
   #:*dark-theme*

   ;; Renderer interface
   #:ffi-buffer-load
   #:ffi-buffer-stop
   #:ffi-buffer-reload
   #:ffi-buffer-zoom-in
   #:ffi-buffer-zoom-out
   #:ffi-buffer-zoom-reset
   #:ffi-buffer-evaluate-js
   #:ffi-window-show
   #:ffi-window-hide
   #:ffi-window-delete
   #:ffi-window-fullscreen
   #:ffi-window-unfullscreen
   #:ffi-window-maximize
   #:ffi-window-unmaximize

   ;; Status buffer
   #:status-buffer-show
   #:status-buffer-hide
   #:status-buffer-update
   #:status-buffer-set-left
   #:status-buffer-set-center
   #:status-buffer-set-right

   ;; Message buffer
   #:message
   #:echo
   #:echo-info
   #:echo-warning
   #:echo-error
   #:echo-success
   #:echo-debug

   ;; History
   #:add-history-entry
   #:search-history
   #:list-history
   #:clear-history
   #:history-list
   #:history-current

   ;; DOM
   #:make-element
   #:make-text-node
   #:make-document
   #:append-child
   #:get-element-by-id
   #:query-selector
   #:query-selector-all
   #:get-text-content
   #:render-html
   #:parse-html

   ;; Concurrency
   #:make-channel
   #:channel-send
   #:channel-receive
   #:chan!
   #:chan?
   #:run-thread
   #:with-protect

   ;; Time utilities
   #:now
   #:timestamp

   ;; Types
   #:url-designator
   #:maybe
   #:list-of

   ;; Conditions
   #:mnyxt-condition
   #:mnyxt-error
   #:mnyxt-warning
   #:configuration-error
   #:buffer-error
   #:window-error

   ;; Input/Keyscheme
   #:define-keyscheme
   #:bind-key
   #:unbind-key
   #:lookup-key
   #:set-current-keyscheme
   #:normal-keyscheme

   ;; Files
   #:make-download
   #:start-download
   #:cancel-download
   #:list-downloads
   #:add-bookmark
   #:remove-bookmark
   #:list-bookmarks
   #:save-session
   #:restore-session

   ;; Start
   #:main
   #:version-string
   #:print-help))
