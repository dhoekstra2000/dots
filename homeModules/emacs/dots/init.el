;; -*- lexical-binding: t; -*-
(use-package emacs
  :config
  (setq custom-file (expand-file-name "custom.el" user-emacs-directory))
  (load custom-file)

  (setq inhibit-startup-screen t)

  (tool-bar-mode -1)
  (menu-bar-mode -1)
  (scroll-bar-mode -1)

  (setq display-line-numbers-type 'relative)
  (global-display-line-numbers-mode +1)

  (global-visual-line-mode t)

  (add-to-list 'default-frame-alist '(fullscreen . maximized))
  (add-to-list 'default-frame-alist '(auto-raise . t))

  (defun my/set-font-faces ()
    (set-face-attribute 'default nil :font "Cascadia Code" :height 120))

  (if (daemonp)
      (add-hook 'after-make-frame-functions
		(lambda (frame)
		  (with-selected-frame frame
		    (my/set-font-faces))))
    (my/set-font-faces))

  (let ((backup-dir (expand-file-name "backup/" user-emacs-directory)))
    (unless (file-exists-p backup-dir)
      (make-directory backup-dir))
    (setq backup-directory-alist `(("." . ,backup-dir))))

  (let ((auto-save-dir (expand-file-name "auto-save/" user-emacs-directory)))
    (unless (file-exists-p auto-save-dir)
      (make-directory auto-save-dir))
    (setq auto-save-file-name-transforms
	  `((".*" ,auto-save-dir t)))))

(use-package recentf
  :init
  (recentf-mode t)
  :bind (("C-x C-r" . recentf-open))
  :config
  (setq recentf-max-saved-items 50))

(use-package doom-themes
  :config
  (defun dh/noctalia-load-theme ()
    "Load theme based on noctalia theme mode"
    (interactive)
    (mapc #'disable-theme custom-enabled-themes)
    (if (executable-find "noctalia")
	(let ((theme-name (nth 1 (string-split
				  (string-trim
				   (shell-command-to-string "noctalia msg color-scheme-get")) " ")))
	      (theme-mode
 	       (string-trim (shell-command-to-string "noctalia msg theme-mode-get"))))
	  (cond
	   ((and (string= theme-name "Gruvbox") (string= theme-mode "light"))
	    (load-theme 'doom-gruvbox-light t))
	   ((and (string= theme-name "Gruvbox") (string= theme-mode "dark"))
	    (load-theme 'doom-gruvbox t))
	   ((and (string= theme-name "Nord") (string= theme-mode "light"))
	    (load-theme 'doom-nord-light t))
	   ((and (string= theme-name "Nord") (string= theme-mode "dark"))
	    (load-theme 'doom-nord t)))
      nil)))
  (dh/noctalia-load-theme))

(use-package doom-modeline
  :config
  (doom-modeline-mode t))

(use-package evil
  :init
  (setq evil-want-integration t
	evil-want-keybinding nil)
  :config
  (evil-mode 1))

(use-package evil-collection
  :after evil
  :config
  (evil-collection-init))

(use-package evil-escape
  :after evil
  :config
  (setq evil-escape-key-sequence "fj")
  (evil-escape-mode))

(use-package git-gutter
  :config
  (setq git-gutter:update-interval 0.02)
  (global-git-gutter-mode +1))

(use-package projectile
  :init
  (projectile-mode +1)
  :bind (:map projectile-mode-map
	      ("C-c p" . projectile-command-map)))

(use-package orderless
  :custom
  (orderless-matching-styles '(orderless-prefixes))
  (completion-ignore-case t)
  :config
  (setq completion-styles '(basic substring initials orderless)
	completion-category-overrides '((file (styles basic partial-completion)))))

(use-package corfu
  :demand t
  :hook (after-init . global-corfu-mode)
  :custom
  (corfu-auto t)
  (corfu-auto-delay 0.1)
  (corfu-auto-prefix 1)
  (corfu-quit-no-match t)
  (corfu-quit-at-boundary 'separator)
  (corfu-on-exact-match 'show)
  :bind
  (("C-l" . completion-at-point))
  :config
  (keymap-unset corfu-map "TAB")
  (keymap-unset corfu-map "RET")
  (setq corfu-popupinfo-delay '(1.25 . 0.5))
  (corfu-popupinfo-mode 1)
  (with-eval-after-load 'savehist
    (corfu-history-mode 1)
    (add-to-list 'savehist-additional-variables 'corfu-history)))

(use-package cape
  :init
  (add-hook 'completion-at-point-functions #'cape-file))

(use-package vertico
  :demand t
  :diminish
  :bind (:map minibuffer-local-map
	      ("C-n" . vertico-next)
	      ("C-p" . vertico-previous)
	      ("C-;" . vertico-insert))
  :custom
  (vertico-cycle t)
  :config
  (vertico-mode t))

(use-package vertico-directory
  :after vertico
  :ensure nil
  :bind (:map vertico-map
	      ("C-h" . vertico-directory-delete-word)))

(use-package marginalia
  :custom
  (marginalia-align 'right)
  :config
  (marginalia-mode t))

(use-package consult
  :bind (("C-x b" . consult-buffer)))

(use-package which-key
  :defer 0
  :diminish which-key-mode
  :config
  (which-key-mode)
  (setq which-key-idle-delay 0.5))

(use-package pdf-tools
  :mode ("\\.pdf\\'" . pdf-view-mode)
  :hook ((pdf-view-mode . (lambda ()
			    (display-line-numbers-mode -1)
			    (blink-cursor-mode -1)))
	 (pdf-view-mode . pdf-sync-minor-mode))
  :bind
  (:map pdf-view-mode-map
	("o" . pdf-outline)))

(use-package auctex
  :hook ((LaTeX-mode . TeX-fold-mode)
	 (LaTeX-mode . turn-on-reftex))
  :config
  (setq TeX-auto-save t)
  (setq TeX-parse-self t)
  (setq-default TeX-master nil)
  (setq TeX-view-program-selection '((output-pdf "Sioyek"))
	TeX-source-correlate-mode t)
  
  (add-hook 'TeX-after-compilation-finished-functions #'TeX-revert-document-buffer))

(use-package reftex
  :config
  (setq reftex-label-alist
	'(("definition" ?d "def:" "~\\ref{%s}" t ("Definition" "Def.") -2)
	  ("lemma" ?h "stmt:" "~\\ref{%s}" t ("Lemma" "Lem.") -2)
	  ("proposition" ?h "stmt:" "~\\ref{%s}" t ("Proposition" "Prop.") -2)
	  ("theorem" ?h "stmt:" "~\\ref{%s}" t ("Theorem") -2)
	  ("corollary" ?h "stmt:" "~\\ref{%s}" t ("Corollary" "Cor.") -2))
	reftex-insert-label-flags '("s" "sfthd")))

(use-package citar
  :defer t
  :custom
  (citar-bibliography '("~/kDrive/Library/biblio.bib"))
  :bind
  (("C-c w b o" . citar-open-files)
   ("C-c w b O" . citar-open)
   ("C-c w b n" . citar-open-notes)
   ("C-c w b c" . citar-insert-citation))
  :config
  (require 'oc-csl)
  (setq citar-citeproc-csl-style (expand-file-name "chicago-author-date.csl" user-emacs-directory)
	citar-format-reference-function #'citar-citeproc-format-reference
	citar-file-open-functions '(("html" . citar-file-open-external)
				    ("pdf" . citar-file-open-external)
				    (t . find-file))))

(use-package bibtex
  :init
  (setq bibtex-dialect 'biblatex
	bibtex-autokey-names 3
	bibtex-autokey-names-stretch 1
	bibtex-autokey-additional-names "EtAl"
	bibtex-autokey-name-case-convert-function #'capitalize
	bibtex-autokey-year-title-separator ":"
	bibtex-autokey-titleword-separator "-"
	bibtex-dialect 'biblatex)

  (defvar my/bibtex-attachment-directory
    (expand-file-name "~/kDrive/Library/files/"))
  (defvar my/bibtex-relative-attachment-path
    "files/")

  (defun my/bibtex-add-file ()
    "Prompt for file name to add to entry. Move it to a specific folder"
    (interactive)
    (unless (derived-mode-p 'bibtex-mode)
      (user-error "This only works in bibtex-mode"))

    (save-excursion
      (bibtex-beginning-of-entry)

      (let* ((entry (bibtex-parse-entry))
	     (key (cdr (assoc "=key=" entry)))
	     (source (read-file-name "Select attachment: "))
	     (extension (or (file-name-extension source) ""))
	     (filename (if (string-empty-p extension)
			   key
			 (concat key "." extension)))
	     (destination-directory
	      (expand-file-name my/bibtex-attachment-directory))
	     (destination
	      (expand-file-name filename destination-directory))
	     (file-field
	      (concat my/bibtex-relative-attachment-path filename)))

	(unless key
	  (user-error "Could not determine BibLaTeX entry key"))

	(unless (file-directory-p destination-directory)
	  (user-error "Destination directory does not exist"))

	(when (file-exists-p destination)
          (unless (yes-or-no-p
                   (format "File %s already exists. Overwrite? " destination))
            (user-error "Attachment operation cancelled")))

	(rename-file source destination t)

	(bibtex-make-field "file" t t)
	(insert file-field)

      (message "Added attachment for %s: %s" key destination))))
  :bind
  (:map bibtex-mode-map
	("C-c b f" . my/bibtex-add-file)))

(use-package biblio
  :bind
  ("C-c w b b" . biblio-lookup)
  :init
  (setq biblio-crossref-user-email-address "d.hoekstra@uu.nl"
	biblio-bibtex-use-autokey t))

(use-package cdlatex
  :hook ((LaTeX-mode . cdlatex-mode)
	 (org-mode . org-cdlatex-mode))
  :bind (:map cdlatex-mode-map
	      ("<tab>" . cdlatex-tab))
  :config
  (setq cdlatex-use-dollar-to-ensure-math nil
	cdlatex-insert-auto-labels-in-env-templates nil)

  (setq cdlatex-math-modify-alist
	'((?B "\\mathbb" nil t nil nil)))

  (setq cdlatex-math-symbol-alist
	'((?: ("\\colon")))))

(use-package yasnippet
  :hook
  (post-self-insert . my/yas-try-expanding-auto-snippets)
  :config
  (yas-global-mode 1)
  (setq yas-triggers-in-field t)

  (defun my/yas-try-expanding-auto-snippets ()
    (when (and (boundp 'yas-minor-mode) yas-minor-mode)
      (let ((yas-buffer-local-condition ``(require-snippet-condition . auto)))
        (yas-expand)))))

(use-package cdlatex
  :hook ((cdlatex-tab . yas-expand)
         (cdlatex-tab . cdlatex-in-yas-field))
  :config
  (use-package yasnippet
    :bind (:map yas-keymap
		("<tab>" . yas-next-field-or-cdlatex)
		("TAB" . yas-next-field-or-cdlatex))
    :config
    (defun cdlatex-in-yas-field ()
      ;; Check if we're at the end of the Yas field
      (when-let* ((_ (overlayp yas--active-field-overlay))
                  (end (overlay-end yas--active-field-overlay)))
        (if (>= (point) end)
            ;; Call yas-next-field if cdlatex can't expand here
            (let ((s (thing-at-point 'sexp)))
              (unless (and s (assoc (substring-no-properties s)
                                    cdlatex-command-alist-comb))
                (yas-next-field-or-maybe-expand)
                t))
          ;; otherwise expand and jump to the correct location
          (let (cdlatex-tab-hook minp)
            (setq minp
                  (min (save-excursion (cdlatex-tab)
                                       (point))
                       (overlay-end yas--active-field-overlay)))
            (goto-char minp) t))))

    (defun yas-next-field-or-cdlatex nil
      (interactive)
      "Jump to the next Yas field correctly with cdlatex active."
      (if
          (or (bound-and-true-p cdlatex-mode)
              (bound-and-true-p org-cdlatex-mode))
          (cdlatex-tab)
        (yas-next-field-or-maybe-expand)))))

(use-package org-mode
  :custom
  (org-directory (file-truename "~/kDrive/Org/"))
  (org-agenda-files `(,org-directory))
  (org-cite-global-bibliography `(,(file-truename "~/kDrive/Library/biblio.bib")))
  (org-capture-templates
   '(("q" "Question" entry (file "questions.org") "%?\n")))
  :bind
  (("C-c a" . org-agenda)
   ("C-c c" . org-capture)))
  
(use-package org-roam
  :custom
  (org-roam-directory (file-truename "~/kDrive/Org/Roam/"))
  :bind
  (("C-c n n" . org-roam-dailies-capture-today)
   ("C-c n l" . org-roam-buffer-toggle)
   ("C-c n f" . org-roam-node-find)
   ("C-c n c" . org-roam-capture)
   ("C-c n i" . org-roam-node-insert))
  :config
  (setq org-roam-capture-templates
	'(("m" "main" plain
	   "%?"
	   :if-new (file+head "main/%<%Y%m%d%H%M%S>-${slug}.org" "#+title: ${title}\n")
	   :immediate-finish t
	   :unnarrowed t)
	  ("r" "reference" plain "%?"
	   :if-new (file+head
		    "reference/${citar-citekey}.org" "#+title: ${title}\n")
	   :immediate-finish t
	   :unnarrowed t)))

  (cl-defmethod org-roam-node-type ((node org-roam-node))
    "Return TYPE of NODE."
    (condition-case nil
	(file-name-nondirectory
	 (directory-file-name
	  (file-name-directory
	   (file-relative-name (org-roam-node-file node) org-roam-directory))))
      (error "")))

  (setq org-roam-node-display-template
	(concat "${type:15} ${title:*} " (propertize "${tags:10}" 'face 'org-tag)))

  (defun douwe/tag-new-node-as-draft ()
    (org-roam-tag-add '("draft")))
  (add-hook 'org-roam-capture-new-node-hook #'douwe/tag-new-node-as-draft)

  (org-roam-db-autosync-mode))

(use-package citar-org-roam
  :after (citar org-roam)
  :config
  (setq citar-org-roam-note-title-template "${author editor} - ${title}")
  (setq citar-org-roam-capture-template-key "r")
  (citar-org-roam-mode))

(use-package lsp-ltex-plus
  :defer t
  :custom
  (lsp-ltex-plus-diagnostics-provider 'flycheck)
  (lsp-ltex-plus-language "en-GB")
  :init
  (lsp-ltex-plus-enable-for-modes))

(use-package flycheck
  :custom
  (flycheck-chktex-extra-flags '("-n3"))
  :config
  (add-hook 'after-init-hook #'global-flycheck-mode))


(use-package eglot
  :config
  (add-hook 'prog-mode-hook
	    (lambda ()
	      (add-hook 'before-save-hook 'eglot-format nil t)))
  (dolist (mode '((nix-mode . ("nixd"))))
    (add-to-list 'eglot-server-programs mode)))

(provide 'init)
;;; init.el ends here
