(prefer-coding-system 'utf-8)

;;; Packages

(defvar bootstrap-version)
(let ((bootstrap-file
       (expand-file-name
        "straight/repos/straight.el/bootstrap.el"
        (or (bound-and-true-p straight-base-dir)
            user-emacs-directory)))
      (bootstrap-version 7))
  (unless (file-exists-p bootstrap-file)
    (with-current-buffer
        (url-retrieve-synchronously
         "https://raw.githubusercontent.com/radian-software/straight.el/develop/install.el"
         'silent 'inhibit-cookies)
      (goto-char (point-max))
      (eval-print-last-sexp)))
  (load bootstrap-file nil 'nomessage))

(straight-use-package 'use-package)
(setq straight-use-package-by-default t)

(use-package straight-overview
  :straight (:host github :repo "alberti42/straight-overview")
  :commands (straight-overview)
  :custom (straight-overview-show 'all))

(use-package ytr
  :straight (:host github :repo "xenodium/ytr"))

(use-package grease
  :straight (:host github :repo "mwac-dev/grease.el")
  :commands (grease-open grease-toggle grease-here)
  :init
  ;; Icons (requires nerd-icons package)
  (setq grease-use-icons t)              ; Set to nil to disable icons

  ;; Sorting options
  (setq grease-sort-method 'type)        ; Default sort method
  ;; Available methods:
  ;;   'type      - Directories first, then files (default)
  ;;   'name      - Alphabetical by name
  ;;   'size      - By file size (smallest first)
  ;;   'size-desc - By file size (largest first)
  ;;   'date      - By modification date (oldest first)
  ;;   'date-desc - By modification date (newest first)
  ;;   'extension - By file extension

  (setq grease-sort-directories-first t) ; Always show dirs first (for non-type sorts)

  ;; Hidden files
  (setq grease-show-hidden nil)          ; Set to t to show dotfiles by default

  ;; Preview window
  (setq grease-preview-window-width 0.4) ; Preview takes 40% of frame width
  (setq grease-preview-writable nil)     ; Set to t to make file previews editable

  ;; Confirmations
  (setq grease-skip-confirm-for-simple-edits nil)
  ;; When set to t, saves simple edits without asking first.
  ;; Simple edits: no deletes, up to 5 creates, up to 1 copy,
  ;; and up to 1 move/rename on the same local/remote filesystem.
  )

(use-package agent-shell
  :straight (:host github :repo "xenodium/agent-shell")
  :custom
  (agent-shell-anthropic-authentication
   (agent-shell-anthropic-make-authentication :login t))
  :config
  (setq agent-shell-anthropic-claude-environment
        (agent-shell-make-environment-variables
         "CLAUDE_CODE_EXECUTABLE" (executable-find "claude"))))

(use-package gypsum
  :straight (:host github :repo "davidhmartin/gypsum"))

;;; Matugen + Gypsum integration

(load (expand-file-name "matugen-gypsum"
                        (file-name-directory load-file-name))
      nil 'nomessage)
(matugen-gypsum-mode 1)

;;; Custom functions

(defun my/clipboard-copy-with-pbcopy (text)
  (let ((process-connection-type nil))
    (let ((proc (start-process "pbcopy" "*Messages*" "pbcopy")))
      (process-send-string proc text)
      (process-send-eof proc))))

(defun my/clipboard-paste-with-pbpaste ()
  (shell-command-to-string "pbpaste"))

(defun my/clipboard-copy-with-wl-copy (text)
  (let* ((default-directory "/")
         (proc (make-process :name "wl-copy"
                             :buffer nil
                             :command '("wl-copy" "-n")
                             :connection-type 'pipe
                             :noquery t)))
    (process-send-string proc text)
    (process-send-eof proc)))

(defun my/clipboard-paste-with-wl-paste ()
  (let ((default-directory "/"))
    (with-temp-buffer
      (call-process "wl-paste" nil t nil "-n" "-t" "text/plain;charset=utf-8")
      (unless (= (point-min) (point-max))
        (buffer-string)))))

(defun my/clipboard-copy-text (text)
  "Copy TEXT to the system clipboard without touching the kill ring."
  (cond
   ((and (eq system-type 'darwin) (executable-find "pbcopy"))
    (my/clipboard-copy-with-pbcopy text))
   ((executable-find "wl-copy")
    (my/clipboard-copy-with-wl-copy text))
   (t
    (user-error "No system clipboard copy command available"))))

(defun my/clipboard-paste-text ()
  "Return text from the system clipboard without touching the kill ring."
  (cond
   ((and (eq system-type 'darwin) (executable-find "pbpaste"))
    (my/clipboard-paste-with-pbpaste))
   ((executable-find "wl-paste")
    (my/clipboard-paste-with-wl-paste))
   (t
    (user-error "No system clipboard paste command available"))))

(defun my/clipboard-copy-region (beg end)
  "Copy the active region to the system clipboard only."
  (interactive "r")
  (unless (use-region-p)
    (user-error "No active region"))
  (my/clipboard-copy-text (buffer-substring-no-properties beg end))
  (deactivate-mark)
  (message "Copied region to system clipboard"))

(defun my/clipboard-yank ()
  "Insert text from the system clipboard without using the kill ring."
  (interactive)
  (let ((text (my/clipboard-paste-text)))
    (if (and text (< 0 (length text)))
        (insert text)
      (message "System clipboard is empty"))))

(defun my-move-beginning-of-line ()
  "Move point to indentation, or to beginning of line if already there."
  (interactive "^")
  (let ((orig-point (point)))
    (back-to-indentation)
    (when (= orig-point (point))
      (move-beginning-of-line 1))))

(defun my-undo-redo-transient-map ()
  "Activate a transient map for chaining undo/redo with u/r."
  (let ((map (make-sparse-keymap)))
    (define-key map (kbd "u") #'my-undo)
    (define-key map (kbd "r") #'my-redo)
    (set-transient-map map t)))

(defun my-undo ()
  (interactive)
  (undo)
  (my-undo-redo-transient-map))

(defun my-redo ()
  (interactive)
  (undo-redo)
  (my-undo-redo-transient-map))

;;; Keybindings

(global-set-key (kbd "C-a") #'my-move-beginning-of-line)
(global-set-key (kbd "C-z") #'my-undo)
(global-set-key (kbd "C-S-z") #'my-redo)
(global-set-key (kbd "C-S-c") #'my/clipboard-copy-region)
(global-set-key (kbd "C-S-v") #'my/clipboard-yank)
