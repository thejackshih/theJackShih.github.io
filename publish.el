;;; publish.el --- Build blog with org-publish -*- lexical-binding: t; -*-

(require 'ox-publish)

;; 若有安裝 htmlize，開啟 CSS 模式做程式碼高亮
(when (require 'htmlize nil t)
  (setq org-html-htmlize-output-type 'css))

;; 關閉 Org 預設的內嵌 CSS 與 JS，改用我們自己的 style.css
(setq org-html-head-include-default-style nil
      org-html-head-include-scripts nil
      org-html-validation-link nil
      org-export-with-broken-links 'mark)

;; 匯出 HTML 時，將 ../../static/images/ 轉為 /images/
(defun my/fix-image-path-filter (text backend _info)
  "將匯出 HTML 中的 ../../static/images/ 轉為 /images/。"
  (when (org-export-derived-backend-p backend 'html)
    (replace-regexp-in-string "\\.\\./\\.\\./static/images/" "/images/" text)))

(add-to-list 'org-export-filter-link-functions #'my/fix-image-path-filter)

;; 自訂首頁 (Sitemap) 每篇文章的顯示格式：日期 - 標題
(defun my/sitemap-format-entry (entry style project)
  "格式化首頁文章列表項目。"
  (cond ((not (directory-name-p entry))
	 (format "%s - [[file:%s][%s]]"
		 (format-time-string "%Y-%m-%d" (org-publish-find-date entry project))
		 entry
		 (org-publish-find-title entry project)))
	((eq style 'tree)
	  (file-name-nondirectory (directory-file-name entry)))
	(t entry)))

;; 網頁共用 <head>、頁首導覽列、頁尾
(defvar my/html-head
  "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">
<link rel=\"stylesheet\" href=\"/css/style.css\">
<link rel=\"stylesheet\" href=\"/css/htmlize.css\">")

(defvar my/html-preamble
  "<header class=\"site-header\">
  <nav>
    <a class=\"site-title\" href=\"/\">Code Apprentice</a>
  </nav>
</header>")

(defvar my/html-postamble
  "<footer class=\"site-footer\">
  <p>© Jack Shih · Built with Emacs &amp; Org-mode</p>
</footer>")

;; org-publish 專案設定
(setq org-publish-project-alist
      `(("org-notes"
	 :base-directory "./org"
	 :base-extension "org"
	 :publishing-directory "./public"
	 :recursive t
	 :publishing-function org-html-publish-to-html
	 :headline-levels 4
	 :with-toc nil
	 :section-numbers nil
	 :with-author nil
	 :with-date t
	 :html-doctype "html5"
	 :html-html5-fancy t
	 :html-head ,my/html-head
	 :html-preamble ,my/html-preamble
	 :html-postamble ,my/html-postamble
	 ;; 用 sitemap 自動產生首頁 index.org
	 :auto-sitemap t
	 :sitemap-filename "index.org"
	 :sitemap-title "Code Apprentice"
	 :sitemap-sort-files anti-chronologically
	 :sitemap-format-entry my/sitemap-format-entry)

	("static"
	 :base-directory "./static"
	 :base-extension "css\\|png\\|jpg\\|jpeg\\|gif\\|svg\\|ico"
	 :publishing-directory "./public"
	 :recursive t
	 :publishing-function org-publish-attachment)

	("blog" :components ("org-notes" "static"))))

;; 每次從命令列執行時強制重編或增量建置
(defun my/build-blog ()
  (org-publish "blog" t))

(defun my/build-blog-batch ()
  "在獨立的乾淨 Emacs batch 程序中建置部落格（約 5 秒完成）。"
  (interactive)
  (let ((default-directory (expand-file-name "~/github/theJackShih.github.io/")))
    (compile "emacs --batch --no-init-file --load publish.el --funcall my/build-blog")))
