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
   #:define-theme
   #:config
   #:set-config
   #:reset-config
   #:list-config
   #:describe-config
   #:locate-config-file
   #:ensure-config-file
   #:edit-config
   #:load-preset
   #:list-presets
   #:+default-theme+
   #:+dark-theme+
   #:+minimal-theme+
   #:*current-theme*
   #:set-current-theme

   ;; Mode system
   #:define-mode
   #:enable-modes*
   #:disable-modes*
   #:find-submode
   #:enabled-modes
   #:mode-enabled-p
   #:base-mode
   ;; Additional modes
   #:normal-mode
   #:insert-mode
   #:caret-mode
   #:pass-mode
   #:help-mode
   #:prompt-mode
   #:read-only-mode
   #:dark-mode
   #:no-images-mode
   #:no-javascript-mode
   #:focus-mode
   #:zen-mode
   ;; Mode utilities
   #:mode-active-p
   #:toggle-mode
   #:list-active-modes
   #:describe-mode

   ;; Command system
   #:define-command
   #:execute-command
   #:register-command
   #:find-command
   #:list-commands
   #:commandp
   #:list-commands-by-prefix
   ;; Page commands
   #:zoom-in
   #:zoom-out
   #:zoom-reset
   #:load-url
   #:stop-loading
   #:evaluate-javascript
   #:view-page-info
   #:copy-current-url
   #:new-window
   #:new-buffer
   #:close-buffer
   ;; Search commands
   #:search-web
   #:search-google
   #:search-bing
   #:search
   ;; History commands
   #:show-history
   #:clear-history
   ;; Bookmark commands
   #:add-bookmark
   #:list-bookmarks
   #:open-bookmark
   ;; Buffer management
   #:list-buffers
   #:kill-buffer
   #:kill-all-buffers-except-current
   #:duplicate-buffer
   ;; Developer tools
   #:inspect-element
   #:view-source
   #:evaluate-javascript-in-buffer
   #:toggle-debug-mode
   ;; Settings
   #:set-zoom-level
   #:toggle-images
   #:toggle-javascript
   ;; Help
   #:show-help
   #:show-version
   #:show-bindings
   ;; Quick actions
   #:home
   #:bookmark-home
   #:paste-and-go
   #:copy-url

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
   #:ffi-clear-cookies

   ;; Renderer backend
   #:initialize-renderer
   #:start-gtk-event-loop
   #:shutdown-renderer
   #:navigate-back
   #:navigate-forward
   #:get-page-title
   #:get-page-url
   #:get-loading-p

   ;; Windows GUI
   #:show-console-gui
   #:show-windows-message
   #:show-startup-message
   #:create-gui-window
   #:show-gui-window
   #:process-window-events
   #:start-gui-event-loop
   #:ffi-window-show-gui
   #:shutdown-gui

   ;; WebView2 Renderer
   #:check-webview2-availability
   #:initialize-webview2
   #:create-webview2-buffer
   #:webview2-buffer-load
   #:webview2-buffer-reload
   #:webview2-buffer-stop
   #:webview2-buffer-evaluate-js
   #:webview2-buffer-zoom
   #:webview2-buffer-zoom-in
   #:webview2-buffer-zoom-out
   #:webview2-buffer-zoom-reset
   #:webview2-navigate-back
   #:webview2-navigate-forward
   #:webview2-setup-event-handlers
   #:webview2-buffer-set-html
   #:webview2-configure-settings
   #:webview2-get-cookies
   #:webview2-set-cookie
   #:webview2-clear-cookies
   #:webview2-setup-download-handler
   #:webview2-status

   ;; Enhanced Windows GUI
   #:show-enhanced-console-gui
   #:show-minimal-console-gui
   #:show-windows-message-enhanced
   #:show-startup-message-enhanced
   #:create-gui-window-enhanced
   #:show-gui-window-enhanced
   #:process-window-events-enhanced
   #:start-gui-event-loop-enhanced
   #:ffi-window-show-gui-enhanced
   #:shutdown-gui-enhanced
   #:initialize-win32-renderer

   ;; Clipboard
   #:clipboard-get-text
   #:clipboard-set-text
   #:clipboard-get-text-wsh
   #:clipboard-set-text-wsh
   #:clipboard-set-text-vbs
   #:copy-to-clipboard
   #:paste-from-clipboard
   #:copy-url-to-clipboard
   #:copy-title-to-clipboard
   #:copy-link-at-point
   #:paste-and-go
   #:paste-and-search
   #:clipboard-add-to-history
   #:clipboard-show-history
   #:clipboard-clear-history
   #:clipboard-status
   #:initialize-clipboard

   ;; Download
   #:make-download
   #:start-download
   #:cancel-download
   #:pause-download
   #:resume-download
   #:delete-download
   #:find-download
   #:list-downloads
   #:list-active-downloads
   #:clear-completed-downloads
   #:set-default-download-path
   #:show-download-notification
   #:download-progress-string
   #:download-status
   #:initialize-download-manager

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
