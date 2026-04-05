;;;; package.lisp - Main package definition for mnyxt
;;;; SPDX-FileCopyrightText: Atlas Engineer LLC
;;;; SPDX-License-Identifier: BSD-3-Clause

(defpackage #:mnyxt
  (:documentation "Main package for mnyxt browser.")
  (:use #:common-lisp
        #:alexandria
        #:quri)
  (:shadow
   ;; Shadow conflicting CL symbols
   #:open
   #:close
   #:find
   #:position)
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
   #:channel

   ;; Global state
   #:*headless-p*
   #:*run-from-repl-p*
   #:*options*
   #:*current-theme*
   #:*current-buffer*
   #:*current-window*
   #:*current-prompt-buffer*

   ;; Current object accessors
   #:current-buffer
   #:current-window
   #:current-prompt-buffer

   ;; Context macros
   #:with-current-buffer
   #:with-current-window
   #:with-current-prompt-buffer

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
   #:list-commands-by-prefix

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
   #:handlers
   #:clear-hook
   #:hook-empty-p
   #:hook-size

   ;; Prompt buffer
   #:prompt
   #:make-prompt-buffer
   #:show-prompt-buffer
   #:hide-prompt-buffer
   #:prompt-buffer-input
   #:prompt-buffer-complete-input
   #:prompt-buffer-abort
   #:prompt-buffer-insert
   #:prompt-buffer-delete-backward
   #:prompt-buffer-delete-forward
   #:prompt-buffer-move-cursor
   #:prompt-buffer-clear
   #:prompt-buffer-complete

   ;; Buffer operations
   #:make-buffer
   #:delete-buffer
   #:buffer-list
   #:url
   #:title
   #:load-url
   #:reload-buffer
   #:switch-to-buffer
   #:find-buffer-by-name
   #:find-buffer-by-id
   #:history-backwards
   #:history-forwards
   #:add-history

   ;; Window operations
   #:make-window
   #:window-make
   #:delete-window
   #:delete-current-window
   #:window-list
   #:toggle-fullscreen
   #:toggle-maximize
   #:ffi-window-set-buffer
   #:set-window-title

   ;; Browser operations
   #:make-browser
   #:quit
   #:focus-window
   #:focus-buffer
   #:list-buffers
   #:list-windows
   #:do-buffers
   #:do-windows
   #:map-buffers
   #:map-windows

   ;; User files
   #:*config-file*
   #:*auto-config-file*
   #:*user-data-dir*
   #:*user-config-dir*
   #:*user-cache-dir*
   #:ensure-directories
   #:file-exists-p
   #:directory-exists-p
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
   #:color-blend
   #:+default-theme+
   #:+dark-theme+
   #:+minimal-theme+

   ;; Renderer interface
   #:ffi-buffer-load
   #:ffi-buffer-stop
   #:ffi-buffer-reload
   #:ffi-buffer-zoom-in
   #:ffi-buffer-zoom-out
   #:ffi-buffer-zoom-reset
   #:ffi-buffer-evaluate-js
   #:ffi-buffer-get-property
   #:ffi-buffer-set-property
   #:ffi-window-show
   #:ffi-window-hide
   #:ffi-window-focus
   #:ffi-window-set-size
   #:ffi-window-set-position
   #:ffi-window-delete
   #:ffi-window-fullscreen
   #:ffi-window-unfullscreen
   #:ffi-window-maximize
   #:ffi-window-unmaximize
   #:ffi-status-buffer-show
   #:ffi-status-buffer-update
   #:ffi-message-buffer-show
   #:ffi-message-buffer-hide
   #:ffi-prompt-buffer-show
   #:ffi-prompt-buffer-hide
   #:ffi-prompt-buffer-update
   #:ffi-prompt-buffer-set-completions
   #:ffi-grab-keyboard
   #:ffi-ungrab-keyboard
   #:ffi-set-key-handler
   #:ffi-set-resource-handler
   #:ffi-block-resource
   #:ffi-download-start
   #:ffi-download-cancel
   #:ffi-download-pause
   #:ffi-download-resume
   #:ffi-get-cookies
   #:ffi-set-cookie
   #:ffi-clear-cookies
   #:ffi-buffer-search
   #:ffi-buffer-search-next
   #:ffi-buffer-search-prev
   #:ffi-buffer-search-clear

   ;; Status buffer
   #:status-buffer-show
   #:status-buffer-hide
   #:status-buffer-toggle
   #:status-buffer-update
   #:status-buffer-set-left
   #:status-buffer-set-center
   #:status-buffer-set-right
   #:status-buffer-set-all
   #:status-buffer-clear
   #:generate-status-line
   #:update-buffer-status
   #:update-modes-status
   #:show-progress
   #:show-loading
   #:hide-loading

   ;; Message buffer
   #:message
   #:echo
   #:echo-info
   #:echo-warning
   #:echo-error
   #:echo-success
   #:echo-debug
   #:message-buffer-show
   #:message-buffer-hide
   #:message-buffer-clear
   #:+message-info+
   #:+message-warning+
   #:+message-error+
   #:+message-success+
   #:+message-debug+

   ;; History
   #:add-history-entry
   #:search-history
   #:list-history
   #:clear-history
   #:history-list
   #:history-current
   #:history-position
   #:history-length
   #:history-can-backward-p
   #:history-can-forward-p
   #:find-history-entry-by-url
   #:find-history-entry-by-title
   #:delete-history-entry
   #:delete-history-by-url
   #:delete-history-by-date
   #:load-history-file
   #:save-history
   #:initialize-history
   #:history-statistics
   #:history-top-sites

   ;; DOM
   #:make-element
   #:make-text-node
   #:make-comment-node
   #:make-document
   #:append-child
   #:prepend-child
   #:insert-before
   #:insert-after
   #:remove-child
   #:replace-child
   #:get-attribute
   #:set-attribute
   #:remove-attribute
   #:has-attribute-p
   #:list-attributes
   #:add-class
   #:remove-class
   #:toggle-class
   #:has-class-p
   #:get-element-by-id
   #:get-elements-by-class-name
   #:get-elements-by-tag-name
   #:query-selector
   #:query-selector-all
   #:get-text-content
   #:set-text-content
   #:render-html
   #:parse-html
   #:buffer-dom
   #:buffer-query-selector
   #:buffer-query-selector-all

   ;; Concurrency
   #:make-channel
   #:channel-send
   #:channel-receive
   #:chan!
   #:chan?
   #:run-thread
   #:with-protect
   #:evaluate
   #:evaluate-async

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
   #:emacs-keyscheme
   #:vi-keyscheme
   #:make-input-context
   #:find-input-context
   #:set-input-context
   #:define-key
   #:parse-key-string
   #:handle-key-event
   #:handle-key-sequence

   ;; Files
   #:make-download
   #:start-download
   #:cancel-download
   #:pause-download
   #:resume-download
   #:delete-download
   #:find-download
   #:list-downloads
   #:clear-completed-downloads
   #:add-bookmark
   #:remove-bookmark
   #:find-bookmark
   #:find-bookmarks-by-tag
   #:find-bookmarks-by-folder
   #:list-bookmarks
   #:add-bookmark-tag
   #:remove-bookmark-tag
   #:move-bookmark-to-folder
   #:initialize-bookmarks
   #:load-bookmark-file
   #:save-bookmarks
   #:export-bookmarks
   #:import-bookmarks
   #:save-session
   #:restore-session
   #:clear-session
   #:file-dialog-open
   #:file-dialog-save
   #:file-dialog-select-directory

   ;; Start
   #:main
   #:version-string
   #:print-version
   #:print-help
   #:initialize-mnyxt
   #:parse-command-line
   #:repl-loop
   #:help
   #:start-event-loop
   #:stop-event-loop
   #:export-always))
