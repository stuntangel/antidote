;;; matugen-gypsum.el --- Bridge Matugen colors to Gypsum themes -*- lexical-binding: t; -*-

;; Author: Ryan
;; Version: 0.1.0
;; Package-Requires: ((emacs "27.1") (gypsum "2.0.0"))
;; Keywords: faces, themes

;;; Commentary:

;; Reads a Matugen-generated color file and feeds the primary accent
;; and background into Gypsum's palette generator.  The result is a
;; minimal-highlighting theme (Alabaster philosophy) whose hues track
;; your wallpaper via Matugen.
;;
;; Enable `matugen-gypsum-mode' to watch the color file for changes
;; and regenerate the theme automatically.

;;; Code:

(require 'filenotify)
(require 'gypsum)

(defgroup matugen-gypsum nil
  "Bridge Matugen color palettes to Gypsum themes."
  :prefix "matugen-gypsum-"
  :group 'faces)

(defcustom matugen-gypsum-colors-file
  (expand-file-name "emacs/matugen-colors.conf"
                    (or (getenv "XDG_CONFIG_HOME")
                        (expand-file-name "~/.config")))
  "Path to the Matugen-generated color file."
  :type 'file
  :group 'matugen-gypsum)

(defcustom matugen-gypsum-theme-name "matugen-gypsum"
  "Name for the generated Gypsum theme."
  :type 'string
  :group 'matugen-gypsum)

(defvar matugen-gypsum--file-watch nil
  "File notification descriptor for the color file.")

(defvar matugen-gypsum--inhibit nil
  "Non-nil while a reload is in progress, to prevent re-entry.")

(defvar matugen-gypsum--debounce-timer nil
  "Timer for debouncing file change events.")

(defun matugen-gypsum--read-colors ()
  "Parse the Matugen color file into an alist of (SYMBOL . HEX-STRING)."
  (when (file-exists-p matugen-gypsum-colors-file)
    (let (colors)
      (with-temp-buffer
        (insert-file-contents matugen-gypsum-colors-file)
        (goto-char (point-min))
        (while (re-search-forward
                "^\\([a-z_-]+\\) *= *\\(#[0-9a-fA-F]+\\)" nil t)
          (push (cons (intern (match-string 1)) (match-string 2)) colors)))
      colors)))

;;;###autoload
(defun matugen-gypsum-reload ()
  "Read Matugen colors and generate a Gypsum theme."
  (interactive)
  (unless matugen-gypsum--inhibit
    (let ((colors (matugen-gypsum--read-colors)))
      (if (not colors)
          (message "matugen-gypsum: No colors in %s" matugen-gypsum-colors-file)
        (let* ((bg (or (cdr (assq 'background colors))
                       (cdr (assq 'surface colors))
                       "#1E1E1E"))
               (seed (or (cdr (assq 'primary colors))
                         (cdr (assq 'accent colors))
                         "#3498DB"))
               (variant (if (gypsum-color-dark-p bg) 'dark 'light))
               (palette (gypsum-palette-generate seed variant))
               (palette (gypsum-palette-change-background palette bg)))
          (setq matugen-gypsum--inhibit t)
          (unwind-protect
              (gypsum-generate-from-palette
               matugen-gypsum-theme-name palette)
            (run-with-timer 2.0 nil
                            (lambda () (setq matugen-gypsum--inhibit nil))))
          (message "matugen-gypsum: Generated (seed %s, bg %s)" seed bg))))))

(defun matugen-gypsum--on-file-change (event)
  "Handle file notification EVENT, debounced and filtered."
  (when (and (not matugen-gypsum--inhibit)
             (memq (nth 1 event) '(changed created))
             (equal (file-name-nondirectory (nth 2 event))
                    (file-name-nondirectory matugen-gypsum-colors-file)))
    (when matugen-gypsum--debounce-timer
      (cancel-timer matugen-gypsum--debounce-timer))
    (setq matugen-gypsum--debounce-timer
          (run-with-idle-timer 0.5 nil #'matugen-gypsum-reload))))

;;;###autoload
(define-minor-mode matugen-gypsum-mode
  "Watch the Matugen color file and regenerate the Gypsum theme on changes."
  :global t
  :lighter nil
  (if matugen-gypsum-mode
      (progn
        (if (display-graphic-p)
            (run-with-idle-timer 0.2 nil #'matugen-gypsum-reload)
          (add-hook 'emacs-startup-hook
                    (lambda ()
                      (run-with-idle-timer 0.2 nil #'matugen-gypsum-reload))))
        (let ((dir (file-name-directory matugen-gypsum-colors-file)))
          (when (and dir (file-directory-p dir))
            (setq matugen-gypsum--file-watch
                  (file-notify-add-watch
                   dir '(change) #'matugen-gypsum--on-file-change)))))
    (when matugen-gypsum--file-watch
      (file-notify-rm-watch matugen-gypsum--file-watch)
      (setq matugen-gypsum--file-watch nil))))

(provide 'matugen-gypsum)
;;; matugen-gypsum.el ends here
