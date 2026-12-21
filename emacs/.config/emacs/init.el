;;; init.el --- Tangled from init.org -*- lexical-binding: t; -*-

(defun start/org-babel-tangle-config ()
  "Automatically tangle our init.org config file when we save it."
  (interactive)
  (when (and (buffer-file-name)
             (derived-mode-p 'org-mode)
             ;; file-truename resolves the stow symlink so the directory
             ;; compares equal to user-emacs-directory.
             (equal (file-truename (file-name-directory (buffer-file-name)))
                    (file-truename (expand-file-name user-emacs-directory))))
    (let ((org-confirm-babel-evaluate nil)
          (warning-minimum-level :error)      ;; Suppress warnings, they are annoying
          (byte-compile-warnings nil))        ;; Disable byte-compile warnings
      (org-babel-tangle))))

;; :local is important -- without it the save hook becomes global and fires
;; on every save of every buffer once any org file has been opened.
(add-hook 'org-mode-hook
          (lambda () (add-hook 'after-save-hook #'start/org-babel-tangle-config nil :local)))

(defun start/display-startup-time ()
  (message "Emacs loaded in %s with %d garbage collections."
           (format "%.2f seconds"
                   (float-time
                    (time-subtract after-init-time before-init-time)))
           gcs-done))

(add-hook 'emacs-startup-hook #'start/display-startup-time)

(setq use-package-always-ensure t)
;; Record per-package load times so `M-x use-package-report' can show
;; what startup is spending its time on. Negligible overhead.
(setq use-package-compute-statistics t)

;; Note: Org ELPA (orgmode.org/elpa) was retired in 2022 -- org ships from GNU ELPA.
(setq package-archives '(("melpa" . "https://melpa.org/packages/") ;; Sets default package repositories
                         ("elpa" . "https://elpa.gnu.org/packages/")
                         ("nongnu" . "https://elpa.nongnu.org/nongnu/")))
;; Prefer stable GNU/nonGNU releases over MELPA snapshots when a package is
;; on both; MELPA remains the fallback for everything else.
(setq package-archive-priorities '(("elpa" . 3) ("nongnu" . 2) ("melpa" . 1)))

(use-package no-littering
  :demand t
  :init
  (setq no-littering-etc-directory (expand-file-name "etc/" user-emacs-directory)
        no-littering-var-directory "~/.local/share/emacs/")
  :config
  ;; Route backups and auto-save files into var/backup/ and var/auto-save/
  ;; (and skip them for /tmp and TRAMP files, which could leak secrets).
  ;; Backups themselves are enabled in Good Defaults.
  (no-littering-theme-backups)
  ;; Don't clutter recentf with our own state files.
  (with-eval-after-load 'recentf
    (add-to-list 'recentf-exclude
                 (recentf-expand-file-name no-littering-var-directory))
    (add-to-list 'recentf-exclude
                 (recentf-expand-file-name no-littering-etc-directory))))

(use-package emacs
  :custom
  ;; Menu/tool/scroll bars are disabled in early-init.el via frame params
  ;; (they're never drawn), so we don't repeat the mode toggles here.
  (inhibit-startup-screen t)  ;; Disable welcome screen

  (delete-selection-mode t)   ;; Select text and delete it by typing.
  (electric-indent-mode nil)  ;; Turn off the weird indenting that Emacs does by default.
  (electric-pair-mode t)      ;; Turns on automatic parens pairing

  (blink-cursor-mode nil)     ;; Don't blink cursor
  (global-auto-revert-mode t) ;; Automatically reload file and show changes if the file has changed
  (auto-revert-avoid-polling t)  ;; Use inotify file notifications instead of polling every 5s
  (auto-revert-check-vc-info t)  ;; Keep the modeline branch name honest after external git ops
  (global-auto-revert-non-file-buffers t) ;; Dired listings refresh when the directory changes too
  (use-dialog-box nil)           ;; Mouse-triggered commands prompt in the minibuffer, not a GTK popup
  (context-menu-mode t)          ;; Right-click opens a proper context menu

  (recentf-mode t)            ;; Enable recent file mode (needed by consult-recent-file)
  (save-place-mode t)         ;; Reopen files at the cursor position you left them at
  (savehist-mode t)           ;; Persist minibuffer history (vertico ordering) across sessions
  ;; Never persist `command-history': `magit-status' records its whole
  ;; refresh cache as an argument, which bloated savehist.el to 425MB.
  (savehist-ignored-variables '(command-history))

  (winner-mode t)             ;; Undo/redo window layouts with C-c left / C-c right
  (repeat-mode t)             ;; Repeat command chords by the last key (e.g. C-x o o o)
  (global-so-long-mode t)     ;; Stay responsive in files with very long lines (minified, etc.)

  (display-line-numbers-width 4)          ;; Fixed width for line numbers (prevents horizontal shift)
  ;; Line numbers via prog/conf hooks below (not globally) so terminals,
  ;; org, dired, help buffers etc. stay clean.
  (column-number-mode t)                  ;; Display column in mode line

  (mouse-wheel-progressive-speed nil)     ;; Disable progressive speed when scrolling
  (mouse-drag-copy-region t)              ;; Mouse selection goes straight to the kill ring
  (mouse-shift-adjust-mode t)             ;; Emacs 31: S-click-drag extends the selection

  (ring-bell-function 'ignore)            ;; No beeping or flashing, ever (C-g etc.)

  (use-short-answers t)       ;; Use short answers (y instead of yes)

  ;; Minibuffer behavior
  (enable-recursive-minibuffers t)          ;; Allow M-x etc. while a minibuffer prompt is open
  (minibuffer-depth-indicate-mode t)        ;; ...and show [2] so nesting is visible
  (read-file-name-completion-ignore-case t) ;; Case-insensitive file prompts
  (read-buffer-completion-ignore-case t)    ;; Case-insensitive buffer prompts

  ;; Undo history is trimmed at GC once it passes these; the stock 160KB
  ;; throws away most of the tree vundo (C-c u) could otherwise show.
  (undo-limit (* 64 1024 1024))         ;; 64MB  (default 160KB)
  (undo-strong-limit (* 96 1024 1024))  ;; 96MB  (default 240KB)
  (undo-outer-limit (* 960 1024 1024))  ;; 960MB (default 24MB)

  (kill-do-not-save-duplicates t)    ;; Don't clutter the kill ring with repeats
  (save-interprogram-paste-before-kill t) ;; Push the system clipboard onto the kill ring before a kill overwrites it
  (help-window-select t)             ;; Focus help windows so q dismisses them immediately
  (sentence-end-double-space nil)    ;; Single space ends a sentence (fixes M-a/M-e, filling)
  (ffap-machine-p-known 'reject)     ;; Don't ping hostname-looking text at point during find-file

  ;; Windows
  (switch-to-buffer-obey-display-actions t) ;; C-x b and friends respect `display-buffer-alist' too
  (window-combination-resize t)             ;; Splitting rebalances all siblings, not just the split window

  ;; Matching parens (`show-paren-mode' is on by default)
  (show-paren-delay 0)
  (show-paren-context-when-offscreen 'overlay) ;; Overlay the opening line when it's scrolled off screen

  ;; Assume left-to-right text; skips bidirectional scanning on long lines.
  (bidi-paragraph-direction 'left-to-right)
  (bidi-inhibit-bpa t)

  (mouse-wheel-tilt-scroll t)        ;; Horizontal scrolling from a touchpad / tilt wheel

  ;; This config is GNU-stowed symlinks into a git repo -- without this Emacs
  ;; asks "Symbolic link to Git-controlled source file; follow link?" constantly.
  (vc-follow-symlinks t)

  ;; Emacs 31 quality-of-life
  (kill-region-dwim 'emacs-word)   ;; C-w with no region kills the word before point
  (delete-pair-push-mark t)        ;; delete-pair marks what was inside, so C-x C-x selects it
  (ibuffer-human-readable-size t)  ;; KB/MB in ibuffer instead of raw byte counts

  (indent-tabs-mode nil)
  (tab-width 2)

  ;; Backups and auto-save as cheap data-loss insurance. no-littering routes
  ;; both into ~/.local/share/emacs/ (backup/ and auto-save/), so nothing
  ;; lands next to the real files.
  (make-backup-files t)
  (backup-by-copying t)       ;; Don't break symlinks/hardlinks (stowed files!)
  (version-control t)         ;; Numbered backups...
  (delete-old-versions t)     ;; ...pruned automatically
  (kept-new-versions 6)
  (kept-old-versions 2)
  (auto-save-default t)       ;; Periodic #file# snapshots between saves
  (create-lockfiles nil)      ;; No .#file symlinks -- they churn Vite/Phoenix watchers,
                              ;; and protect nothing on a single-user machine
  :hook
  (prog-mode . hs-minor-mode) ;; Enable folding hide/show globally
  (prog-mode . display-line-numbers-mode) ;; Line numbers where they matter...
  (conf-mode . display-line-numbers-mode) ;; ...including config-file modes
  :init
  ;; `keyboard-escape-quit' also runs `delete-other-windows' when there are
  ;; multiple windows -- a stray ESC nukes the window layout. This is the
  ;; same command minus that branch (and the buried-buffer one).
  (defun start/escape-quit ()
    "Quit the minibuffer, a prefix arg, or an active region -- nothing else."
    (interactive)
    (cond ((region-active-p) (deactivate-mark))
          ((> (minibuffer-depth) 0) (abort-recursive-edit))
          (current-prefix-arg nil)
          ((> (recursion-depth) 0) (exit-recursive-edit))
          (buffer-quit-function (funcall buffer-quit-function))))
  :config
  ;; Move customization variables to a separate file so init.el stays clean.
  (setq custom-file (locate-user-emacs-file "custom-vars.el"))
  (load custom-file 'noerror 'nomessage)
  ;; `C-x r j i' jumps to this config. A file register is the stock way to
  ;; keep a file one chord away without spending a binding on it.
  (set-register ?i (cons 'file (locate-user-emacs-file "init.org")))
  ;; Zoom uses the stock keys: `C-x C-+' / `C-x C--' then keep pressing
  ;; + / - (0 resets), or Ctrl + mouse wheel. `C--' stays `negative-argument'.
  :bind ([escape] . start/escape-quit)) ;; Escape quits prompts without touching windows

;; Code folding (hs-minor-mode is enabled on prog-mode above). Emacs 31 made
;; it worth using: tree-sitter-aware blocks and org-style cycling.
(use-package hideshow
  :ensure nil
  :custom
  ;; Emacs 31 fold markers in the fringe are off: `hs--add-indicators' runs
  ;; under jit-lock and, in tree-sitter modes, walks the syntax tree for
  ;; every fontified line. It was ~30% of all allocation while editing
  ;; Python and made the mac feel sluggish.
  (hs-show-indicators nil)
  (hs-display-lines-hidden t)  ;; Emacs 31: "...N lines" on each folded block
  :bind (:map hs-minor-mode-map
              ("C-c h" . hs-cycle)        ;; Cycle block: hide -> hide nested -> show
              ("C-c H" . hs-toggle-all))) ;; Fold/unfold the whole buffer

;; Isearch: the built-in search is better than it looks once tuned.
(use-package isearch
  :ensure nil
  :custom
  (isearch-lazy-count t)                 ;; Show (3/17) match counter
  (lazy-count-prefix-format "(%s/%s) ")
  (isearch-allow-motion t)               ;; M-< / M-> / C-v / M-v jump between matches instead of exiting
  (isearch-allow-scroll 'unlimited)      ;; Scrolling doesn't end the search, and may scroll the
                                         ;; match out of view (t snaps the window back to it)
  (isearch-repeat-on-direction-change t) ;; C-r right after C-s goes to the previous match immediately
  (isearch-wrap-pause 'no-ding)          ;; Wrap around silently instead of failing first
  (search-whitespace-regexp ".*?")       ;; A space matches anything on the line: "foo bar" finds foo_baz_bar
  :bind (:map isearch-mode-map
              ("C-." . isearch-forward-thing-at-point))) ;; Search for the thing under point

(use-package window
  :ensure nil
  :custom
  (display-buffer-alist
   '(;; Ephemeral noise -> shallow bottom side window
     ("\\*\\(Messages\\|Warnings\\|Backtrace\\|Compile-Log\\|Occur\\)\\*"
      (display-buffer-in-side-window)
      (window-height . 0.25) (side . bottom) (slot . 0))
     ;; Compilation / test-runner output -> taller bottom window
     ("\\*compilation\\*"
      (display-buffer-in-side-window)
      (window-height . 0.30) (side . bottom) (slot . 1))
     ;; Flymake diagnostics list (C-c e l uses consult, but the buffer too)
     ("\\*Flymake diagnostics"
      (display-buffer-in-side-window)
      (window-height . 0.25) (side . bottom) (slot . 2))
     ;; Documentation -> right side window ([Hh]elp also catches *helpful ...*)
     ("\\*\\([Hh]elp\\|eldoc\\|devdocs\\)"
      (display-buffer-in-side-window)
      (window-width . 0.35) (side . right) (slot . 0))
     ;; A book being read (see Reading) -> left half, kept by `C-x 1' so the
     ;; terminal beside it can take over the rest of the frame.
     ((derived-mode . nov-mode)
      (display-buffer-in-side-window)
      (window-width . 0.5) (side . left) (slot . 0)
      (window-parameters . ((no-delete-other-windows . t)))))))

(use-package avy
  :bind (("C-;" . avy-goto-char-timer)
         :map isearch-mode-map
         ("C-;" . avy-isearch))  ;; Jump to one of the highlighted isearch matches
  :config
  ;; After avy-goto-char-timer, press `.' then a target to run embark-act
  ;; there and come back: act on anything you can see without moving point.
  (defun start/avy-action-embark (pt)
    (unwind-protect
        (save-excursion
          (goto-char pt)
          (embark-act))
      (select-window (cdr (ring-ref avy-ring 0))))
    t)
  (setf (alist-get ?. avy-dispatch-alist) #'start/avy-action-embark))

(use-package ace-window
  :bind ("M-o" . ace-window)
  :custom
  (aw-keys '(?a ?s ?d ?f ?g ?h ?j ?k ?l)))

(use-package expand-region
  :bind ("C-=" . er/expand-region))

(use-package vundo
  :bind ("C-c u" . vundo))

(use-package general
  :config
  ;; C-c f prefix: finders that have no stock home. Project-scoped finding
  ;; is on the built-in project prefix: C-x p f (files), C-x p p (switch
  ;; project), C-x 4 p f (other window).
  (general-create-definer start/find-keys
    :prefix "C-c f")

  (start/find-keys
    "" '(:ignore t :wk "Find")
    "f" '(consult-find :wk "Find file (all, includes hidden)")
    "d" '(consult-fd :wk "Find file with fd (respects .gitignore)")
    "r" '(consult-recent-file :wk "Recent files")
    "l" '(consult-locate :wk "Locate file (system-wide)"))

  ;; Search lives on the built-in M-s prefix (`search-map'), navigation on
  ;; M-g (`goto-map'), with the keys consult's README uses. Stock bindings
  ;; there (M-s o occur, M-s . symbol at point, M-g g goto-line) are kept.
  (general-define-key
   :keymaps 'search-map
   "l" '(consult-line :wk "Search line in buffer")
   "r" '(consult-ripgrep :wk "Ripgrep in project")
   "g" '(consult-grep :wk "Grep in directory")
   "G" '(consult-git-grep :wk "Git grep in repository"))

  (general-define-key
   :keymaps 'goto-map
   "i" '(consult-imenu :wk "Symbols (imenu)")
   "I" '(consult-imenu-multi :wk "Symbols across project buffers")
   "o" '(consult-outline :wk "Outline headings")
   "m" '(consult-mark :wk "Mark ring")
   "k" '(consult-global-mark :wk "Global mark ring"))

  ;; Buffers and git have stock homes, so no C-c prefixes for them:
  ;; C-x b / C-x 4 b / C-x p b switch buffers (consult versions, see below),
  ;; C-x k kills, C-x x g reverts, C-x C-s / C-x s save. Magit binds
  ;; C-x g (status), C-x M-g (dispatch) and C-c M-g (file dispatch) itself.

  ;; C-c e prefix: Language/Eglot operations
  (general-create-definer start/eglot-keys
    :prefix "C-c e")

  (start/eglot-keys
    "" '(:ignore t :wk "Language/Eglot")
    "e" '(eglot-reconnect :wk "Eglot reconnect")
    "f" '(eglot-format :wk "Format buffer")
    "r" '(eglot-rename :wk "Rename symbol")
    "a" '(eglot-code-actions :wk "Code actions")
    "d" '(eldoc-doc-buffer :wk "Show documentation")
    "l" '(consult-flymake :wk "List diagnostics")
    "n" '(flymake-goto-next-error :wk "Next diagnostic")
    "p" '(flymake-goto-prev-error :wk "Previous diagnostic"))

  ;; C-c t prefix: Toggle operations
  (general-create-definer start/toggle-keys
    :prefix "C-c t")

  (start/toggle-keys
    "" '(:ignore t :wk "Toggle")
    "l" '(display-line-numbers-mode :wk "Line numbers")
    "w" '(visual-line-mode :wk "Visual line mode (wrap)")
    "t" '(consult-theme :wk "Switch theme")
    "f" '(toggle-frame-fullscreen :wk "Fullscreen")
    "m" '(start/markdown-mermaid-mode :wk "Mermaid diagrams"))

  ;; Additional useful global bindings
  (general-define-key
   "C-x b" '(consult-buffer :wk "Switch buffer")  ;; Replace default switch-to-buffer
   "C-x 4 b" '(consult-buffer-other-window :wk "Switch buffer other window")
   "C-x r b" '(consult-bookmark :wk "Jump to bookmark")  ;; Replace bookmark-jump, with preview
   "M-y" '(consult-yank-from-kill-ring :wk "Yank from kill ring")))  ;; Better than yank-pop

;; Protesilaos' ef-themes: a family of legible light/dark themes. ef-owl is
;; the default; the rest are available to consult-theme (C-c t t).
(use-package ef-themes
  :demand t
  :config
  (load-theme 'ef-owl t))

;; Kept installed so the doom-* themes stay available to consult-theme.
(use-package doom-themes
  :defer t)

(use-package ultra-scroll
  :init
  (setq scroll-conservatively 101 ; Never recenter; scroll line-by-line at edges
        scroll-margin 4)          ; Keep 4 lines of context around point
                                  ; (ultra-scroll suspends it during pixel scrolls)
  :config
  (ultra-scroll-mode 1))

(add-to-list 'default-frame-alist '(alpha-background . 98)) ;; For all new frames henceforth

;; `:family' rather than `:font': a family name needs no display to resolve,
;; so this also works when the daemon loads init.el before any frame exists,
;; and emacsclient frames come out right. Don't add a `font' entry to
;; `default-frame-alist' for this: a frame font without a size means the
;; font's default 12pt, and the initial frame re-applies it after init,
;; silently overriding the height set here.
(set-face-attribute 'default nil
                    :family "JetBrainsMono Nerd Font"
                    :height 110)           ;; Tenths of a point: 110 is 11pt
(setq-default line-spacing 0.2)

(use-package doom-modeline
  :init (doom-modeline-mode 1)
  :custom
  (doom-modeline-height 25)     ;; Sets modeline height
  (doom-modeline-bar-width 5))  ;; Sets right bar width

;; Emacs replaces the line number with "??" when the lines around point
;; average more than this many characters, to keep line counting cheap.
;; The default of 200 trips on any prose file where a paragraph is one
;; line (markdown, org), so raise it well past real-world paragraphs.
(setq line-number-display-limit-width 10000)

(use-package nerd-icons)

;; nerd-icons in Dired come from dirvish's `nerd-icons' attribute, so no
;; separate nerd-icons-dired is needed.

(use-package nerd-icons-ibuffer
  :hook (ibuffer-mode . nerd-icons-ibuffer-mode))

(use-package pulsar
  :init (pulsar-global-mode 1)
  :custom
  (pulsar-pulse-on-window-change t)
  :config
  (dolist (cmd '(flymake-goto-next-error flymake-goto-prev-error
                 diff-hl-next-hunk diff-hl-previous-hunk))
    (add-to-list 'pulsar-pulse-functions cmd))
  ;; Jumping from a *compilation* / grep buffer (RET, mouse) as well as M-g n/p.
  (add-hook 'next-error-hook #'pulsar-pulse-line)
  ;; Every consult jump (consult-line, -ripgrep, -imenu, xref, ...). Added
  ;; only once consult is loaded: an earlier add-hook would bind the
  ;; variable and its default `recenter' would never be installed.
  (with-eval-after-load 'consult
    (add-hook 'consult-after-jump-hook #'pulsar-pulse-line)))

(use-package spacious-padding
  :init (spacious-padding-mode 1))

(use-package centaur-tabs
  :demand t
  :custom
  (centaur-tabs-set-icons t)
  (centaur-tabs-icon-type 'nerd-icons)
  (centaur-tabs-gray-out-icons 'buffer)
  ;; For some reason enabling this below breaks tabs in emacsclient
  ;; https://github.com/ema2159/centaur-tabs/issues/127#issuecomment-3865209191
  ;; (centaur-tabs-set-bar 'left)
  (centaur-tabs-set-modified-marker t)
  (centaur-tabs-modified-marker "•")
  (centaur-tabs-close-button "✕")
  (centaur-tabs-cycle-scope 'tabs)
  (centaur-tabs-style "bar")
  (centaur-tabs-height 32)
  :config
  ;; Only show "real" buffers as tabs (skip * and space-prefixed buffers),
  ;; but keep ghostel terminals (*ghostel...*) -- they're working buffers.
  (defun start/tabs-buffer-list ()
    (seq-filter
     (lambda (b)
       (and (buffer-live-p b)
            (let ((name (buffer-name b)))
              (not (or (string-prefix-p " " name)
                       (and (string-prefix-p "*" name)
                            (not (string-prefix-p "*ghostel" name)))
                       (string-prefix-p "PREVIEW ::" name)
                       (string= name ""))))))
     (buffer-list)))
  (setq centaur-tabs-buffer-list-function #'start/tabs-buffer-list)
  ;; Disable the tab bar in transient/popup buffers.
  (dolist (hook '(calendar-mode-hook helpful-mode-hook help-mode-hook))
    (add-hook hook #'centaur-tabs-local-mode))
  (centaur-tabs-mode 1)
  ;; Group tabs by project name; the default `centaur-tabs-buffer-groups'
  ;; derives the name from project.el's `project-current'.
  (centaur-tabs-group-buffer-groups)
  :bind
  (("C-<tab>"   . centaur-tabs-forward)
   ("C-S-<tab>" . centaur-tabs-backward)
   ("C-c t T"   . centaur-tabs-mode)))  ;; Toggle the tab bar on/off

(use-package exec-path-from-shell
  :init
  (when (or (daemonp) (memq window-system '(mac ns x pgtk)))
    (exec-path-from-shell-initialize)))

(use-package project
  :demand t   ;; Load at startup so the keymap below is bound.
  :custom
  ;; On selecting a project, drop straight into the consult file finder
  ;; (mirrors the old projectile-find-file switch action, but with preview).
  (project-switch-commands #'consult-project-extra-find)
  ;; Monorepo support: treat subdirectories with these markers as project
  ;; roots of their own, so Eglot and project commands scope correctly.
  (project-vc-extra-root-markers '("mix.exs" "package.json" "pyproject.toml"
                                   "go.mod" "Cargo.toml"))
  ;; C-x p g (`project-find-regexp') and the xref references commands shell
  ;; out through this; the default is plain grep. Use ripgrep when it is
  ;; installed, grep otherwise.
  (xref-search-program (if (executable-find "rg") 'ripgrep 'grep))
  :config
  ;; Reuse project.el's own `project-prefix-map' (the full native C-x p menu:
  ;; find-regexp, query-replace, shell, eshell, vc-dir, ...) rather than
  ;; hand-maintaining a parallel list. Just swap in the consult finders for
  ;; f/b and add a terminal on m; everything else stays on the native C-x p.
  (keymap-set project-prefix-map "f" #'consult-project-extra-find)
  (keymap-set project-prefix-map "b" #'consult-project-buffer)
  ;; The upstream docstring ("Create an endpoint for accessing different
  ;; project sources") is what C-x p C-h and C-h k show. Say what it does.
  (put 'consult-project-extra-find 'function-documentation
       "Find a file, buffer or known project in the current project, with preview.")
  (put 'consult-project-extra-find-other-window 'function-documentation
       "Like `consult-project-extra-find', but open the result in another window.")
  (keymap-set project-prefix-map "m" #'ghostel-project)
  ;; `project-switch-project' only sets `project-current-directory-override'
  ;; buffer-locally, but consult computes the candidate list lazily inside
  ;; the minibuffer, where that local is invisible. Started from a buffer
  ;; outside any project (e.g. *scratch*), the lookup then falls back to
  ;; `default-directory', finds nothing, and consult-project-extra crashes
  ;; vertico with (wrong-type-argument stringp nil). Bind it dynamically for
  ;; the duration of the switch so every buffer, minibuffer included, sees it.
  (define-advice project-switch-project (:around (orig dir) start/global-override)
    (let ((project-current-directory-override dir))
      (funcall orig dir)))
  ;; Auto-populate project.el's known-projects list from ~/dev, up to two
  ;; directory levels deep -- the replacement for
  ;; projectile-discover-projects-in-search-path. Remembering a directory
  ;; scans its immediate children for projects, so we call it on ~/dev (depth
  ;; 1) and on each of its subdirectories (depth 2). Runs once at startup;
  ;; negligible cost under emacs --daemon since it only runs at server start.
  (defun start/remember-projects ()
    "Discover git projects under ~/dev (one and two levels deep)."
    (let ((root (expand-file-name "~/dev")))
      (when (file-directory-p root)
        (project-remember-projects-under root)
        (dolist (dir (directory-files root t "\\`[^.]"))
          (when (file-directory-p dir)
            (project-remember-projects-under dir))))))
  (start/remember-projects))

(use-package eglot
  :ensure nil
  :hook
  ((python-ts-mode
    elixir-ts-mode heex-ts-mode
    typescript-ts-mode tsx-ts-mode js-ts-mode) . eglot-ensure)
  :custom
  (eglot-events-buffer-config '(:size 0)) ;; Replaces obsolete eglot-events-buffer-size
  (eglot-send-changes-idle-time 0.1)      ;; Snappier diagnostics (default 0.5s)
  (eglot-autoshutdown t)
  (eglot-sync-connect 0)
  (eglot-extend-to-xref t)
  ;; Emacs 31: inline "code action available" hints (eldoc-hint/fringe/margin).
  ;; Some servers make them noisy; keep just the eldoc hint.
  (eglot-code-action-indications '(eldoc-hint))
  :config
  ;; Prefer pyright over pylsp/jedi for Python.
  (add-to-list 'eglot-server-programs
               '((python-ts-mode python-mode) . ("pyright-langserver" "--stdio")))
  ;; Pyright workspace defaults. Django-friendly: basic typing, only diagnose
  ;; open files (faster on big projects). Override per-project via .dir-locals.
  (setq-default eglot-workspace-configuration
                '(:python (:analysis (:typeCheckingMode "basic"
                                      :diagnosticMode "openFilesOnly"
                                      :autoImportCompletions t
                                      :useLibraryCodeForTypes t))))
  ;; Elixir: expert, installed and updated by mise (`mise use -g expert',
  ;; then `mise up'), which names the binary plain `expert' on every OS.
  ;; A hand-downloaded release binary and lexical remain as fallbacks; the
  ;; first one found on PATH wins.
  (setf (alist-get '(elixir-ts-mode elixir-mode heex-ts-mode)
                   eglot-server-programs nil nil #'equal)
        (eglot-alternatives
         '(("expert" "--stdio")
           ("expert_linux_amd64" "--stdio")
           ("start_lexical.sh")))))

(defun start/eglot-capf ()
  "Rebuild `completion-at-point-functions' after Eglot takes over."
  (setq-local completion-at-point-functions
              (list #'cape-file
                    (cape-capf-super #'eglot-completion-at-point
                                     #'yasnippet-capf)
                    #'cape-dabbrev)))

(add-hook 'eglot-managed-mode-hook #'start/eglot-capf)

(use-package apheleia
  :hook (after-init . apheleia-global-mode)
  :config
  ;; Use ruff for Python (fast, modern). Override to 'black if a project prefers.
  (setf (alist-get 'python-ts-mode apheleia-mode-alist) '(ruff-isort ruff))
  (setf (alist-get 'python-mode apheleia-mode-alist) '(ruff-isort ruff)))

(use-package eldoc-box
  :hook (eglot-managed-mode . eldoc-box-hover-at-point-mode)
  :custom
  (eldoc-echo-area-use-multiline-p nil) ;; Keep the echo area quiet; use the box
  (eldoc-box-only-multi-line t)
  (eldoc-box-max-pixel-width 500)
  (eldoc-box-max-pixel-height 300))

(use-package hl-todo
  :hook ((prog-mode yaml-ts-mode conf-mode) . hl-todo-mode))

(use-package devdocs
  :bind ("C-h D" . devdocs-lookup))

(use-package aggressive-indent
  :hook (emacs-lisp-mode . aggressive-indent-mode))

(use-package highlight-defined
  :hook (emacs-lisp-mode . highlight-defined-mode))

(use-package yasnippet
  :hook (prog-mode . yas-minor-mode))

(use-package yasnippet-snippets
  :after yasnippet)

(use-package yasnippet-capf
  :after yasnippet
  :custom
  (yasnippet-capf-lookup-by 'key)) ;; Match on snippet key (not name)

(use-package envrc
  :hook (after-init . envrc-global-mode))

;; setopt (not setq) so the custom setter of treesit-enabled-modes runs.
(setopt treesit-auto-install-grammar 'always ;; Fetch and build missing grammars automatically
        treesit-enabled-modes t)             ;; Prefer every built-in *-ts-mode

(use-package org
  :ensure nil
  :bind
  (("C-c a" . org-agenda)
   ("C-c c" . org-capture))
  :init
  ;; Org gives `<' paren syntax (for timestamps), so electric-pair completes
  ;; it to <> and org-tempo's `<s TAB' leaves a stray `>'. Inhibit pairing
  ;; of `<' in org buffers only.
  (defun start/org-no-angle-pair ()
    (setq-local electric-pair-inhibit-predicate
                (let ((oldp electric-pair-inhibit-predicate))
                  (lambda (c) (or (char-equal c ?<) (funcall oldp c))))))
  :custom
  (org-edit-src-content-indentation 2) ;; Indent src block contents by 2 spaces.
  (org-return-follows-link t)          ;; RET follows links (TOC, URLs, etc.)

  ;; Notes/agenda/capture
  (org-directory "~/org/")
  (org-default-notes-file (expand-file-name "inbox.org" org-directory))
  (org-agenda-files (list org-directory))  ;; Every .org file in ~/org is agenda material
  (org-capture-templates
   '(("t" "Todo" entry (file+headline org-default-notes-file "Tasks")
      "* TODO %?\n  %U\n  %a")           ;; %a links back to where you captured from
     ("n" "Note" entry (file+headline org-default-notes-file "Notes")
      "* %?\n  %U")))
  (org-log-done 'time)                     ;; Timestamp when a TODO flips to DONE

  :hook
  (org-mode . org-indent-mode)
  (org-mode . start/org-no-angle-pair)
  :config
  (make-directory org-directory t)  ;; Ensure ~/org exists so capture/agenda just work
  ;; org-tempo is a module inside org, not a package: `<s TAB' expands to a src block.
  (require 'org-tempo))

(use-package toc-org
  :hook (org-mode . toc-org-mode))

(use-package org-modern
  :hook (org-mode . org-modern-mode)
  :custom (org-modern-block-fringe nil))

(use-package markdown-mode
  :mode (("\\.md\\'"  . gfm-mode)
         ("\\.mdx\\'" . gfm-mode))
  :custom
  (markdown-command "pandoc")
  (markdown-fontify-code-blocks-natively t)
  (markdown-header-scaling t)
  (markdown-italic-underscore t)
  ;; Mostly reading, not writing: hide `**', `#', backticks etc. by default.
  ;; `markdown-toggle-markup-hiding' brings them back per buffer.
  (markdown-hide-markup t))

(use-package valign
  :hook (markdown-mode . valign-mode)
  :custom (valign-fancy-bar t))

(defun start/markdown-truncate-if-table ()
  "Truncate lines when the buffer has a pipe table, so valign can align it."
  (when (save-excursion
          (goto-char (point-min))
          (re-search-forward "^[ \t]*|.*|[ \t]*$" nil t))
    (setq-local truncate-lines t)))

(add-hook 'markdown-mode-hook #'start/markdown-truncate-if-table)

(defvar start/markdown-mermaid-cache-dir
    (no-littering-expand-var-file-name "mermaid/")
    "Where rendered diagrams are kept, named by a hash of their source.")

  (defvar start/markdown-mermaid--pending (make-hash-table :test #'equal)
    "PNG file -> callbacks waiting on the mmdc process rendering it.")

  (defun start/markdown-mermaid--blocks ()
    "Return (BEG END SOURCE) for every fenced mermaid block in the buffer.
END is the start of the line after the closing fence: with
`markdown-hide-markup' the fence line is invisible, and the display engine
drops overlay strings anchored inside invisible text."
    (let (blocks)
      (save-excursion
        (goto-char (point-min))
        (while (re-search-forward "^[ \t]*\\(```+\\|~~~+\\)[ \t]*mermaid[ \t]*$" nil t)
          (let ((beg (match-beginning 0))
                (body (line-beginning-position 2))
                (fence (regexp-quote (match-string 1))))
            (when (re-search-forward (concat "^[ \t]*" fence "[ \t]*$") nil t)
              (push (list beg (line-beginning-position 2)
                          (buffer-substring-no-properties body (match-beginning 0)))
                    blocks)))))
      (nreverse blocks)))

  (defun start/markdown-mermaid--png (source callback)
    "Render mermaid SOURCE to a PNG, then call CALLBACK with (FILE OUTPUT).
  FILE is nil when mmdc failed; OUTPUT is then its error message."
    (let* ((theme (if (eq (frame-parameter nil 'background-mode) 'dark) "dark" "default"))
           (base (expand-file-name (sha1 (concat theme "\n" source))
                                   start/markdown-mermaid-cache-dir))
           (png (concat base ".png"))
           (input (concat base ".mmd")))
      (cond
       ((file-exists-p png) (funcall callback png nil))
       ;; Same diagram already rendering (duplicate block, or a second save).
       ((gethash png start/markdown-mermaid--pending)
        (push callback (gethash png start/markdown-mermaid--pending)))
       (t
        (make-directory start/markdown-mermaid-cache-dir t)
        (write-region source nil input nil 'silent)
        (puthash png (list callback) start/markdown-mermaid--pending)
        (make-process
         :name "mmdc" :buffer (generate-new-buffer " *mmdc*") :noquery t
         ;; -s 2: render at 2x so it stays sharp; scaled back down on display.
         :command (list "mmdc" "-q" "-i" input "-o" png
                        "-b" "transparent" "-t" theme "-s" "2")
         :sentinel
         (lambda (proc _event)
           (unless (process-live-p proc)
             (let ((ok (and (zerop (process-exit-status proc)) (file-exists-p png)))
                   (output (with-current-buffer (process-buffer proc)
                             ;; mmdc colours its errors; drop the escape codes.
                             (string-trim (replace-regexp-in-string
                                           "\e\\[[0-9;]*m" "" (buffer-string)))))
                   (callbacks (gethash png start/markdown-mermaid--pending)))
               (remhash png start/markdown-mermaid--pending)
               (kill-buffer (process-buffer proc))
               (delete-file input)
               (dolist (cb callbacks)
                 (funcall cb (and ok png) output))))))))))

  (defun start/markdown-mermaid--show (ov display &optional png)
    "Put DISPLAY (an image or a string) on its own line below overlay OV.
  When PNG is given, clicking the image opens that file in `image-mode'
  in another window, where it can be viewed at full size and zoomed."
    (overlay-put ov 'after-string
                 (concat (if (stringp display)
                             display
                           (propertize " " 'display display
                                       'help-echo "mouse-1: open diagram full size"
                                       'keymap (let ((map (make-sparse-keymap)))
                                                 (define-key map [mouse-1]
                                                   (lambda () (interactive)
                                                     (find-file-other-window png)))
                                                 map)))
                         "\n")))

  (defun start/markdown-mermaid--overlays ()
    "Return the buffer's mermaid image overlays."
    (seq-filter (lambda (ov) (overlay-get ov 'start/mermaid))
                (overlays-in (point-min) (point-max))))

  (defun start/markdown-mermaid-render ()
    "Show every mermaid block in the buffer as an image below its source."
    (interactive)
    (let* ((stale (start/markdown-mermaid--overlays))
          (win (get-buffer-window))
          (width (when win (window-body-width win t)))
          ;; Cap the height too: an image taller than the window makes a
          ;; display line that can never fit, and redisplay then yanks the
          ;; window back every time you try to scroll up past it.
          (height (when win (floor (* 0.8 (window-body-height win t))))))
      (pcase-dolist (`(,beg ,end ,source) (start/markdown-mermaid--blocks))
        ;; Reuse the block's overlay so the old image stays up until the new
        ;; one is ready, instead of flashing a placeholder on every save.
        (let ((ov (or (seq-find (lambda (o) (= (overlay-start o) beg)) stale)
                      (make-overlay beg end))))
          (setq stale (delq ov stale))
          (move-overlay ov beg end)
          (overlay-put ov 'evaporate t)
          (overlay-put ov 'start/mermaid source)
          (unless (overlay-get ov 'after-string)
            (start/markdown-mermaid--show
             ov (propertize "Rendering mermaid…" 'face 'shadow)))
          (start/markdown-mermaid--png
           source
           (lambda (png output)
             ;; Skip if the block was edited or removed while mmdc ran.
             (when (and (overlay-buffer ov)
                        (equal (overlay-get ov 'start/mermaid) source))
               (start/markdown-mermaid--show
                ov (if png
                       (create-image png 'png nil
                                     :max-width width :max-height height
                                     :scale (/ (image-compute-scaling-factor) 2.0))
                     ;; Mermaid's message, minus the JS stack trace under it.
                     (propertize
                      (concat "mermaid: "
                              (substring output 0 (string-match "\n.*://" output)))
                      'face 'error))
                png))))))
      (mapc #'delete-overlay stale)))

  (define-minor-mode start/markdown-mermaid-mode
    "Render mermaid code blocks inline, refreshing on save."
    :lighter " Mermaid"
    (if start/markdown-mermaid-mode
        (progn
          (add-hook 'after-save-hook #'start/markdown-mermaid-render nil t)
          (start/markdown-mermaid-render))
      (remove-hook 'after-save-hook #'start/markdown-mermaid-render t)
      (mapc #'delete-overlay (start/markdown-mermaid--overlays))))

  (add-hook 'markdown-mode-hook
            (lambda ()
              (when (and (display-graphic-p) (executable-find "mmdc"))
                (start/markdown-mermaid-mode 1))))

(add-to-list 'auto-mode-alist '("/\\.env\\(?:\\.[^/]*\\)?\\'" . conf-unix-mode))

(add-hook 'elixir-ts-mode-hook
          (lambda ()
            (push '(">=" . ?\u2265) prettify-symbols-alist)  ;; ≥
            (push '("<=" . ?\u2264) prettify-symbols-alist)  ;; ≤
            (push '("!=" . ?\u2260) prettify-symbols-alist)  ;; ≠
            (push '("==" . ?\u2A75) prettify-symbols-alist)  ;; ⩵
            (push '("=~" . ?\u2245) prettify-symbols-alist)  ;; ≅
            (push '("<-" . ?\u2190) prettify-symbols-alist)  ;; ←
            (push '("->" . ?\u2192) prettify-symbols-alist)  ;; →
            (push '("|>" . ?\u25B7) prettify-symbols-alist)  ;; ▷
            (prettify-symbols-mode 1)))

(defun start/get-authinfo-secret (host user)
  "Return the secret from .authinfo for HOST and USER, or nil if none.
Not interactive on purpose: an interactive call would echo the key."
  ;; Store credentials in ~/.authinfo as:
  ;;   machine api.mistral.ai login bearer password api-key-goes-here
  (let* ((auth-data (car (auth-source-search :max 1 :host host :user user)))
         (secret-function (plist-get auth-data :secret)))
    (and secret-function (funcall secret-function))))

(defun start/api-mistral-get-bearer-token ()
  "Return the bearer token for the Mistral API."
  (start/get-authinfo-secret "api.mistral.ai" "bearer"))

(defun start/codestral-mistral-get-bearer-token ()
  "Return the bearer token for the Mistral Codestral API."
  (start/get-authinfo-secret "codestral.mistral.ai" "bearer"))

(use-package gptel
  :commands (gptel gptel-send gptel-menu)
  :config
  (let ((api-key (start/api-mistral-get-bearer-token)))
    (when api-key
      (setq gptel-model 'mistral-small
            gptel-backend
            (gptel-make-openai "MistralLeChat"
              :host "api.mistral.ai"
              :endpoint "/v1/chat/completions"
              :protocol "https"
              :key api-key
              :models '("mistral-small"))))))

(use-package minuet
  :bind
  (("M-i" . #'minuet-show-suggestion) ;; use overlay for completion
   ("C-c m i" . #'minuet-complete-with-minibuffer) ;; use minibuffer for completion
   ("C-c m c" . #'minuet-configure-provider)
   :map minuet-active-mode-map
   ;; These keymaps activate only when a minuet suggestion is displayed in the current buffer
   ("M-p" . #'minuet-previous-suggestion) ;; invoke completion or cycle to next completion
   ("M-n" . #'minuet-next-suggestion) ;; invoke completion or cycle to previous completion
   ("M-A" . #'minuet-accept-suggestion) ;; accept whole completion
   ;; Accept the first line of completion, or N lines with a numeric-prefix:
   ;; e.g. C-u 2 M-a will accepts 2 lines of completion.
   ("M-a" . #'minuet-accept-suggestion-line)
   ("M-e" . #'minuet-dismiss-suggestion))

  :init
  ;; Auto-suggest only when the Codestral key exists. Without the guard the
  ;; mode would start in every prog buffer with no provider and fail on each
  ;; attempt. Suggestions can still be invoked by hand (M-i) either way.
  (when (start/codestral-mistral-get-bearer-token)
    (add-hook 'prog-mode-hook #'minuet-auto-suggestion-mode))
  :config
  (let ((api-key (start/codestral-mistral-get-bearer-token)))
    (when api-key
      (setenv "CODESTRAL_API_KEY" api-key)
      ;; M-x minuet-configure-provider switches provider/model interactively.
      (setq minuet-provider 'codestral)
      (minuet-set-optional-options minuet-codestral-options :stop ["\n\n"])
      (minuet-set-optional-options minuet-codestral-options :max_tokens 256))))

(use-package shell-maker
  :defer t)

(use-package acp
  :vc (:url "https://github.com/xenodium/acp.el")
  :defer t)

(use-package agent-shell
  :vc (:url "https://github.com/xenodium/agent-shell")
  :defer t)

;; Sidebar layout for agent-shell. Was only recorded in custom-vars.el
;; (via a manual package-vc-install); declared here so a fresh machine gets it.
(use-package agent-shell-sidebar
  :vc (:url "https://github.com/cmacrae/agent-shell-sidebar")
  :defer t)

(use-package ghostel
  ;; No global key: `C-x m' stays `compose-mail'. Open a terminal with
  ;; `C-x p m' (project root, see Project) or `M-x ghostel'.
  :bind (:map ghostel-semi-char-mode-map
         ("C-s" . consult-line)              ;; Search the terminal buffer
         ("M-<backspace>" . ghostel-backward-kill-word)
         ("M-p" . (lambda () (interactive) (ghostel-send-key "p" "ctrl")))
         ("M-n" . (lambda () (interactive) (ghostel-send-key "n" "ctrl"))))
  :custom
  ;; Keys that stay with Emacs in semi-char mode. On top of the defaults:
  ;; `M-o' for ace-window and `C-M-v'/`C-M-S-v' to page the book (see Reading).
  (ghostel-keymap-exceptions
   '("C-c" "C-x" "C-u" "C-h" "M-x" "M-:" "C-\\"
     "M-o" "C-M-v" "C-M-S-v"))
  :config
  ;; A terminal at project root is available on `C-x p m'. We don't add it to
  ;; `project-switch-commands' because that's set to a single command
  ;; (`consult-project-extra-find') so switching a project jumps straight into
  ;; the file finder -- there's no dispatch menu to append to.
  ;; Let the terminal call back into Emacs (e.g. open magit from the shell).
  (add-to-list 'ghostel-eval-cmds
               '("magit-status-setup-buffer" magit-status-setup-buffer)))

;; Route eshell visual commands (top, htop, less, ...) through ghostel.
(use-package ghostel-eshell
  :ensure nil
  :after ghostel
  :hook (eshell-load . ghostel-eshell-visual-command-mode))

;; Run `compile'/`recompile' output inside a ghostel terminal.
(use-package ghostel-compile
  :ensure nil
  :after ghostel
  :hook (after-init . ghostel-compile-global-mode))

(defvar start/test-runner-alist
  '((python-ts-mode
     :run            "python %f"
     :test-all       "python -m pytest"
     :test-file      "python -m pytest %f"
     :test-at-point  "python -m pytest %f::%t"
     :test-single    "python -m pytest %f::%t -x")
    (elixir-ts-mode
     :run            "mix run %f"
     :test-all       "mix test"
     :test-file      "mix test %f"
     :test-at-point  "mix test %f:%l"     ;; Elixir selects tests by line
     :test-single    "mix test %f:%l"))
  "Alist of major-mode -> command plist.
Tokens: %f current file, %t test name at point, %l line, %d project root.")

(defvar start/test-name-extractors
  '((python-ts-mode . start/python-test-name-at-point))
  "Alist of major-mode -> function returning the test name at point.")

(defun start/python-test-name-at-point ()
  (save-excursion
    (end-of-line)
    (when (re-search-backward "^\\s-*def \\(test_[A-Za-z0-9_]+\\)" nil t)
      (match-string-no-properties 1))))

(defun start/test--get-config (key)
  (let ((entry (or (alist-get major-mode start/test-runner-alist)
                   (cl-loop for (mode . plist) in start/test-runner-alist
                            when (derived-mode-p mode) return plist))))
    (when entry (plist-get entry key))))

(defun start/test--name-at-point ()
  (let ((fn (alist-get major-mode start/test-name-extractors)))
    (when fn (funcall fn))))

(defun start/test--project-root ()
  ;; if-let is obsolete since Emacs 31; if-let* is the same thing.
  (if-let* ((proj (project-current))) (project-root proj) default-directory))

(defun start/test--quote (s)
  "Shell-quote S, but leave empty strings empty (missing token, not '')."
  (if (string-empty-p s) "" (shell-quote-argument s)))

(defun start/test--resolve-cmd (cmd)
  (let* ((file  (start/test--quote (or (buffer-file-name) "")))
         (root  (start/test--quote (start/test--project-root)))
         (tname (start/test--quote (or (start/test--name-at-point) "")))
         (line  (number-to-string (line-number-at-pos))))
    (thread-last cmd
                 (string-replace "%f" file)
                 (string-replace "%t" tname)
                 (string-replace "%l" line)
                 (string-replace "%d" root))))

(defun start/test--run (key)
  (let ((cmd (start/test--get-config key)))
    (unless cmd
      (user-error "No %s command configured for %s" key major-mode))
    (let* ((resolved (start/test--resolve-cmd cmd))
           ;; With a prefix arg, edit the command before running it.
           (final    (if current-prefix-arg
                         (read-string "Command: " resolved)
                       resolved))
           (default-directory (start/test--project-root)))
      (compile final))))

(defun start/run ()          (interactive) (start/test--run :run))
(defun start/test-all ()     (interactive) (start/test--run :test-all))
(defun start/test-file ()    (interactive) (start/test--run :test-file))
(defun start/test-rerun ()   (interactive) (recompile))
(defun start/test-at-point () (interactive) (start/test--run :test-at-point))
(defun start/test-single ()  (interactive) (start/test--run :test-single))

;; C-c r: a transient menu for the runner. Every option is visible at once,
;; and C-u before a key still prompts to edit the command before running.
(use-package transient
  :ensure nil  ;; Built-in (magit may install a newer copy; same feature name)
  :bind ("C-c r" . start/run-menu)
  :config
  ;; Escape backs out one level of any transient (this menu, magit's),
  ;; like it quits prompts everywhere else. Stock is C-g / ESC ESC ESC.
  (keymap-set transient-map "<escape>" #'transient-quit-one)
  (transient-define-prefix start/run-menu ()
    "Run or test the current file / project."
    [["Run"
      ("r" "Run file"           start/run)
      ("l" "Re-run last command" start/test-rerun)]
     ["Test"
      ("t" "At point"                       start/test-at-point)
      ("s" "At point, stop on first failure" start/test-single)
      ("f" "This file"                      start/test-file)
      ("a" "Whole project"                  start/test-all)]]))

(add-hook 'text-mode-hook #'visual-line-mode)
(add-hook 'text-mode-hook #'visual-wrap-prefix-mode)

(defun start/code-block-body-bounds ()
  "Return (BEG . END) of the body of the code block at point, or nil.
The fence lines themselves are excluded."
  (save-excursion
    (cond
     ((derived-mode-p 'org-mode)
      (let ((el (org-element-at-point)))
        (when (memq (org-element-type el) '(src-block example-block))
          (goto-char (org-element-property :post-affiliated el))
          (forward-line 1)
          (let ((beg (point)))
            ;; :end includes trailing blank lines; back up over them to the
            ;; #+end_src line, whose start is where the body ends.
            (goto-char (org-element-property :end el))
            (skip-chars-backward " \t\n")
            (cons beg (line-beginning-position))))))
     ((derived-mode-p 'markdown-mode)
      (pcase (markdown-code-block-at-point-p)
        (`(,beg ,end)
         (goto-char beg)
         (if (looking-at-p "[ \t]*\\(?:```\\|~~~\\)")
             ;; Fenced: BEG is the opening fence line and END the end of
             ;; the closing one, so the body is the lines in between.
             (progn
               (forward-line 1)
               (let ((body-beg (point)))
                 (goto-char end)
                 (cons body-beg (line-beginning-position))))
           ;; Indented block: no fences, the whole thing is the body.
           (cons beg end))))))))

(defun start/copy-code-block ()
  "Copy the body of the code block at point, without its fence lines."
  (interactive)
  (pcase (start/code-block-body-bounds)
    (`(,beg . ,end)
     (let ((body (buffer-substring-no-properties beg end)))
       ;; Drop the indentation Org adds to block contents, and the
       ;; four-space / tab indent of an unfenced Markdown block.
       (setq body (if (derived-mode-p 'org-mode)
                      (org-remove-indentation body)
                    (replace-regexp-in-string "^\\(?:    \\|\t\\)" "" body)))
       (kill-new body)
       (when (fboundp 'pulsar-highlight-pulse)
         (pulsar-highlight-pulse (cons beg end)))
       (message "Copied %d lines" (length (split-string body "\n" t)))))
    (_ (user-error "Not inside a code block"))))

(with-eval-after-load 'org
  (keymap-set org-mode-map "C-c w" #'start/copy-code-block))
(with-eval-after-load 'markdown-mode
  (keymap-set markdown-mode-map "C-c w" #'start/copy-code-block))

(use-package nov
    :mode ("\\.epub\\'" . nov-mode)
    :custom (nov-text-width t)            ;; Wrap to window width (half-screen pane)
    :hook ((nov-mode . visual-line-mode)
           (nov-mode . start/book-mode))
    :bind (:map nov-mode-map
                ("C-c C-s" . start/book-send-region)))

  (defun start/book-window ()
    "Return the visible window showing an EPUB, if any."
    (seq-find (lambda (w) (with-current-buffer (window-buffer w)
                            (derived-mode-p 'nov-mode)))
              (window-list)))

  (defun start/book-scroll-up ()
    "Page the book forward from any window, crossing chapter boundaries."
    (interactive)
    (if-let* ((w (start/book-window)))
        (with-selected-window w (nov-scroll-up nil))
      (scroll-other-window)))

  (defun start/book-scroll-down ()
    "Page the book backward from any window."
    (interactive)
    (if-let* ((w (start/book-window)))
        (with-selected-window w (nov-scroll-down nil))
      (scroll-other-window-down)))

  (defun start/book-send-region (beg end)
    "Paste the selected code from the book into the visible ghostel terminal."
    (interactive "r")
    (let ((text (buffer-substring-no-properties beg end))
          (term (seq-find (lambda (b) (with-current-buffer b (derived-mode-p 'ghostel-mode)))
                          (mapcar #'window-buffer (window-list)))))
      (unless term (user-error "No visible ghostel window"))
      (with-current-buffer term (ghostel-paste-string text))
      (deactivate-mark)))

  (defvar-keymap start/book-mode-map
    :doc "Keys active while reading a book beside a terminal.")

  (define-minor-mode start/book-mode
    "Read an EPUB in one window while working in another.
Points the other-window scroll commands at the book, and pages it with
nov's own commands so they cross chapter boundaries."
    :global t :lighter " 📖" :keymap start/book-mode-map
    ;; `other-window-for-scrolling' signals if this returns a non-window,
    ;; so fall back to the neighbour when no book is on screen.
    (setq other-window-scroll-default
          (and start/book-mode
               (lambda () (or (start/book-window) (next-window))))))

  ;; Bound here rather than in `defvar-keymap' so the commands above are
  ;; defined first -- keeps a stray typo from silently binding nothing.
  (keymap-set start/book-mode-map "C-M-v"   #'start/book-scroll-up)
  (keymap-set start/book-mode-map "C-M-S-v" #'start/book-scroll-down)

(use-package dired
  :ensure nil
  :custom
  (dired-listing-switches "-lAh --group-directories-first --no-group")
  (dired-dwim-target t)                          ;; Guess target dir from other window
  (dired-kill-when-opening-new-dired-buffer t)   ;; Don't accumulate Dired buffers
  (dired-recursive-copies 'always)
  (dired-recursive-deletes 'top)
  (dired-create-destination-dirs 'ask)
  (delete-by-moving-to-trash t))

;; Hide dotfiles by default; toggle with C-x M-o (dired-omit-mode).
(use-package dired-x
  :ensure nil
  :hook (dired-mode . dired-omit-mode)
  :custom
  (dired-omit-verbose nil)
  (dired-omit-files (concat "\\(?:^\\|/\\)\\.")))

(use-package dirvish
  :init (dirvish-override-dired-mode)
  :custom
  (dirvish-attributes '(nerd-icons subtree-state file-size))
  (dirvish-use-header-line t)
  (dirvish-header-line-format '(:left (path) :right (free-space)))
  (dirvish-subtree-always-show-state t)
  (dirvish-reuse-session 'open)
  (dirvish-preview-dispatchers '(image gif video audio epub archive pdf))
  :bind
  (:map dirvish-mode-map
        ("TAB"   . dirvish-subtree-toggle)
        ("<tab>" . dirvish-subtree-toggle)))

;; Extra font-lock (colored file types/permissions) in Dired buffers.
(use-package diredfl
  :hook (dired-mode . diredfl-mode))

(use-package speedbar
  :ensure nil
  :custom
  (speedbar-window-default-width 25)  ;; Emacs 31: side-window width...
  (speedbar-window-max-width 25)      ;; ...and cap so it doesn't fight other windows
  (speedbar-show-unknown-files t)     ;; Show all files, not just "supported" ones
  (speedbar-prefer-window t)          ;; Emacs 31.1: M-x speedbar docks too, instead of a frame
  ;; NERDTree-ish behavior and looks
  (speedbar-update-flag t)            ;; Follow mode: tree tracks the buffer you're in
  (speedbar-use-images nil)           ;; Text [+]/[-] instead of the 1997 GIF icons
  (speedbar-indentation-width 2)      ;; Default 1 is too cramped to read the tree
  (speedbar-hide-button-brackets-flag t)              ;; "+" instead of "<+>"
  (speedbar-query-confirmation-method 'none-but-delete) ;; Only confirm deletions
  :bind (("C-x t s" . speedbar-window)
         :map speedbar-file-key-map
         ("N" . start/speedbar-create-file)) ;; NERDTree "ma": new file in dir at point
  :init
  (defun start/speedbar-create-file (file)
    "Create FILE (default: directory at point) and open it."
    (interactive
     (list (read-file-name "Create file: " (speedbar-line-directory))))
    (make-directory (file-name-directory (expand-file-name file)) t)
    (unless (file-exists-p file)
      (write-region "" nil file))
    (speedbar-refresh)
    (speedbar-find-file-in-frame (expand-file-name file)))
  :config
  ;; `speedbar-find-file-in-frame' is still frame-era code: with the docked
  ;; side window it ends up calling `switch-to-buffer' from Speedbar's
  ;; *dedicated* window, which falls back to display-buffer and splits the
  ;; editing area (files then alternate between the two panes). Open files
  ;; in the most recently used editing window instead; a buffer already on
  ;; screen just gets its window selected (reuse-window).
  (defun start/speedbar-find-file (orig file)
    (if (and (fboundp 'speedbar-window--live-p) (speedbar-window--live-p))
        (select-window
         (display-buffer (find-file-noselect file)
                         '((display-buffer-reuse-window
                            display-buffer-use-some-window)
                           (some-window . mru))))
      (funcall orig file)))  ;; Old floating-frame speedbar keeps old behavior
  (advice-add 'speedbar-find-file-in-frame :around #'start/speedbar-find-file)

  ;; Upstream bug #2: `speedbar-window-mode' never puts its buffer in
  ;; `speedbar-mode' (the keymap is grafted separately), so the buffer-local
  ;; dframe mouse handlers -- which only the mode body sets -- stay nil and
  ;; every mouse click is silently dropped. Wire them up ourselves. We don't
  ;; call (speedbar-mode) instead: it would wipe the buffer-local kill-hook
  ;; and hscroll setup that speedbar-window-mode installs.
  (defun start/speedbar-window-enable-mouse (&rest _)
    (when (and (boundp 'speedbar-buffer) (buffer-live-p speedbar-buffer))
      (with-current-buffer speedbar-buffer
        (setq dframe-help-echo-function #'speedbar-item-info
              dframe-mouse-click-function #'speedbar-click
              dframe-mouse-position-function #'speedbar-position-cursor-on-line
              truncate-lines t))))  ;; Mode body would set this too; don't wrap long names
  (advice-add 'speedbar-window-mode :after #'start/speedbar-window-enable-mouse))

(use-package magit
  :defer t   ;; Autoloaded; :custom alone would load it at startup
  :custom
  ;; Open the status buffer full-frame, and restore the previous window
  ;; layout when you bury it (q).
  (magit-display-buffer-function #'magit-display-buffer-fullframe-status-v1)
  (magit-bury-buffer-function #'magit-restore-window-configuration)
  (magit-diff-refine-hunk 'all)   ;; Word-level highlighting inside every visible hunk
  (magit-format-file-function #'magit-format-file-nerd-icons)) ;; File-type icons in status/diff

(use-package diff-hl
  :hook ((dired-mode         . diff-hl-dired-mode-unless-remote)
         (magit-pre-refresh  . diff-hl-magit-pre-refresh)
         (magit-post-refresh . diff-hl-magit-post-refresh))
  :init (global-diff-hl-mode)
  :config
  ;; Update the gutter as you type instead of only on save.
  (diff-hl-flydiff-mode 1))

(use-package corfu
  :custom
  (corfu-cycle t)
  (corfu-auto t)
  (corfu-auto-prefix 2)
  (corfu-popupinfo-mode t)
  (corfu-popupinfo-delay 0.5)
  (corfu-separator ?\s)             ;; Orderless field separator, use M-SPC
  (corfu-preview-current nil)       ;; Don't insert completion without confirmation
  (completion-ignore-case t)
  (text-mode-ispell-word-completion nil)  ;; No ispell word completion in text buffers (Emacs 30+)
  (tab-always-indent 'complete)
  :init
  (global-corfu-mode))

(use-package nerd-icons-corfu
  :after corfu
  :init (add-to-list 'corfu-margin-formatters #'nerd-icons-corfu-formatter))

(use-package cape
  :after corfu
  :config
  ;; Capfs are exclusive: the first one with candidates wins, so a bare
  ;; cape-dabbrev would shadow keyword/snippet completion in most buffers.
  ;; Merge the three prog-buffer sources into one candidate list instead.
  ;; (Eglot buffers replace this stack entirely; see the Eglot section.)
  (add-to-list 'completion-at-point-functions
               (cape-capf-super #'cape-dabbrev #'cape-keyword #'yasnippet-capf))
  ;; Added after the merged capf so they end up *before* it. Both are
  ;; narrow -- cape-elisp-block only answers inside an elisp src block,
  ;; cape-file only when the text at point contains a `/' and its directory
  ;; exists -- so they pass everything else through. Behind the merged capf
  ;; they would never get a turn, since dabbrev nearly always has candidates.
  (add-to-list 'completion-at-point-functions #'cape-elisp-block)
  (add-to-list 'completion-at-point-functions #'cape-file))

(use-package hotfuzz)

(use-package orderless
  :custom
  (completion-styles '(hotfuzz orderless basic))
  ;; Without this, Emacs's built-in per-category defaults (buffer, unicode-name,
  ;; ...) take precedence over completion-styles and bypass the styles above.
  (completion-category-defaults nil)
  (completion-category-overrides '((file (styles basic partial-completion hotfuzz)))))

(use-package vertico
  :init
  (vertico-mode))

(use-package vertico-directory
  :ensure nil
  :after vertico
  :bind (:map vertico-map
              ("RET"   . vertico-directory-enter)
              ("DEL"   . vertico-directory-delete-char)
              ("M-DEL" . vertico-directory-delete-word))
  :hook (rfn-eshadow-update-overlay . vertico-directory-tidy))

;; (savehist-mode is enabled in Good Defaults.)

(use-package marginalia
  :after vertico
  :init
  (marginalia-mode))

(use-package nerd-icons-completion
  :after marginalia
  :config
  (nerd-icons-completion-mode)
  :hook
  (marginalia-mode . nerd-icons-completion-marginalia-setup))

(use-package consult-project-extra
  :after (consult project)
  :commands (consult-project-extra-find consult-project-extra-find-other-window))

(use-package consult
  :hook (completion-list-mode . consult-preview-at-point-mode)
  :bind (:map isearch-mode-map
              ;; Hand a live isearch over to consult: M-e edits the search
              ;; string via history, M-s l / M-s L continue it as consult-line(-multi).
              ("M-e"   . consult-isearch-history)
              ("M-s e" . consult-isearch-history)
              ("M-s l" . consult-line)
              ("M-s L" . consult-line-multi))
  :custom
  (consult-narrow-key "<")  ;; `<' then a group key restricts results to one source
  :init
  (setq register-preview-delay 0.5
        register-preview-function #'consult-register-format)
  (advice-add #'register-preview :override #'consult-register-window)
  (setq xref-show-xrefs-function #'consult-xref
        xref-show-definitions-function #'consult-xref)
  ;; Include hidden files, exclude .git
  (setq consult-find-args "find . -not ( -path '*/.git/*' -prune )")
  (setq consult-fd-args "fd --hidden --exclude .git --full-path --color=never")
  :config
  ;; Live preview for the find commands (they default to manual M-.).
  (consult-customize consult-find consult-fd :preview-key 'any)
  (with-eval-after-load 'consult-project-extra
    (consult-customize
     consult-project-extra-find
     consult-project-extra-find-other-window
     :preview-key 'any)))

(use-package embark
  :pin melpa  ;; Track the development snapshot (GNU ELPA's 1.2 release lags behind)
  :bind (("C-." . embark-act)
         ("C-," . embark-dwim)
         ("C-h B" . embark-bindings))
  :init
  (setq prefix-help-command #'embark-prefix-help-command)
  :config
  ;; The eldoc-box hover popup floats over the bottom of the frame, which is
  ;; exactly where Embark lists its actions. Hide it when acting, and cancel
  ;; a doc lookup that is still pending so it can't pop up half a second
  ;; into the menu. Eldoc re-arms itself on the next command, so the popup
  ;; is back as soon as point moves.
  (define-advice embark-act (:before (&rest _) start/hide-eldoc-box)
    (when (bound-and-true-p eldoc-timer)
      (cancel-timer eldoc-timer))
    (when (fboundp 'eldoc-box-quit-frame)
      (eldoc-box-quit-frame))))

(use-package embark-consult
  :pin melpa  ;; Keep in lockstep with embark
  :after (embark consult)
  :hook (embark-collect-mode . consult-preview-at-point-mode))

(use-package helpful
  ;; `helpful-callable' covers both functions and macros (drop-in for describe-function).
  :bind (("C-h f" . helpful-callable)
         ("C-h v" . helpful-variable)
         ("C-h k" . helpful-key)
         ("C-h x" . helpful-command)))

(use-package rainbow-delimiters
  :hook (prog-mode . rainbow-delimiters-mode))

(use-package which-key
  :ensure nil
  :init
  (which-key-mode 1)
  :custom
  (which-key-use-C-h-commands nil)  ;; Leave C-h-after-prefix to embark's searchable menu (see Embark)
  (which-key-side-window-location 'bottom)
  (which-key-sort-order #'which-key-key-order-alpha) ;; Same as default, except single characters are sorted alphabetically
  (which-key-sort-uppercase-first nil)
  (which-key-add-column-padding 1) ;; Number of spaces to add to the left of each column
  (which-key-min-display-lines 6)  ;; Increase the minimum lines to display, because the default is only 1
  (which-key-idle-delay 0.8)       ;; Set the time delay (in seconds) for the which-key popup to appear
  (which-key-max-description-length 25)
  (which-key-allow-imprecise-window-fit nil)) ;; Fixes which-key window slipping out in Emacs Daemon

(use-package ws-butler
  :init (ws-butler-global-mode))

(use-package eldoc
  :ensure nil
  :custom
  (eldoc-help-at-pt t)) ;; Emacs 31: show help-at-point (flymake etc.) via eldoc

(use-package gcmh
  :hook (after-init . gcmh-mode)
  :custom
  (gcmh-idle-delay 5)
  (gcmh-high-cons-threshold (* 16 1024 1024)))
