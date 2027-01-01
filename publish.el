;;; publish.el --- Build blog with org-publish -*- lexical-binding: t; -*-

(require 'ox-publish)

;; 若有安裝 htmlize，開啟 CSS 模式做程式碼高亮
(when (require 'htmlize nil t)
  (setq org-html-htmlize-output-type 'css))

;; 載入額外語言 mode（--no-init-file 時不會自動啟用 ELPA autoload）
(dolist (pkg '(nix-mode powershell vimrc-mode))
  (require pkg nil t))

;; 關閉 Org 預設的內嵌 CSS 與 JS，改用我們自己的 style.css
(setq org-html-head-include-default-style nil
      org-html-head-include-scripts nil
      org-html-validation-link nil
      org-export-with-broken-links 'mark
      org-export-with-sub-superscripts '{})

(defvar my/site-url "https://thejackshih.com"
  "部落格公開網址（結尾不含斜線）。")

(defvar my/site-title "Code Apprentice"
  "部落格名稱。")

(defvar my/site-description "Jack Shih 的技術筆記，涵蓋 Emacs、Nix、Linux 與軟體開發。"
  "部落格預設描述。")

(defun my/format-tags-html (tags &optional class)
  "將 tag 字串清單格式化為 HTML。"
  (when tags
    (format "<span class=\"%s\">%s</span>"
            (or class "post-tags")
            (mapconcat (lambda (tag)
                         (format "<a class=\"tag\" href=\"/tags/#%s\">#%s</a>" tag tag))
                       tags " "))))

(defun my/read-filetags (file)
  "從 Org 檔案開頭讀取 #+filetags: 清單。"
  (when (file-readable-p file)
    (with-temp-buffer
      (insert-file-contents file nil 0 1024)
      (let ((case-fold-search t))
        (when (re-search-forward "^#\\+filetags:[ \t]+\\(.+\\)$" nil t)
          (split-string (string-trim (match-string 1)) ":" t))))))

;; 自訂首頁 (Sitemap) 每篇文章的顯示格式：日期 - 標題 + tags
(defun my/sitemap-format-entry (entry style project)
  "格式化首頁文章列表項目。"
  (cond ((not (directory-name-p entry))
	 (let* ((file (expand-file-name entry (org-publish-property :base-directory project)))
		(tags (my/read-filetags file))
		(tags-org (if tags
			      (concat " "
				      (mapconcat (lambda (tag)
						   (format "[[file:tags/index.org::#%s][#%s]]" tag tag))
						 tags " "))
			    "")))
	   (format "%s - [[file:%s][%s]]%s"
		   (format-time-string "%Y-%m-%d" (org-publish-find-date entry project))
		   entry
		   (org-publish-find-title entry project)
		   tags-org)))
	((eq style 'tree)
	 (file-name-nondirectory (directory-file-name entry)))
	(t entry)))

;; 在文章頁標題下方插入 tags，並將文章連結改寫為 /posts/<slug>/ 目錄形式
(defun my/add-post-tags-filter (text backend info)
  "在匯出的文章 HTML 標題後加入 filetags。"
  (if (and (org-export-derived-backend-p backend 'html)
           (plist-get info :filetags)
           (string-match "</header>" text))
      (let ((tags-html (my/format-tags-html (plist-get info :filetags) "post-header-tags")))
        (replace-match (concat "</header>\n" tags-html) t t text))
    text))

(defun my/rewrite-pretty-urls-filter (text backend info)
  "將文章連結與圖片相對路徑改寫為 clean URL 對應路徑。"
  (if (org-export-derived-backend-p backend 'html)
      (let* ((input-file (plist-get info :input-file))
             (is-post (and input-file
                           (string-match-p "/posts/[^/]+\\.org\\'"
                                           (expand-file-name input-file)))))
        (setq text (replace-regexp-in-string
                    "href=\"\\(?:\\.\\./\\)?posts/\\([^\"/]+\\)\\.html\\(#[^\"]*\\)?\""
                    "href=\"/posts/\\1/\\2\""
                    text))
        (when is-post
          (setq text (replace-regexp-in-string
                      "href=\"\\([^\"/:]+\\)\\.html\\(#[^\"]*\\)?\""
                      "href=\"/posts/\\1/\\2\""
                      text))
          (setq text (replace-regexp-in-string
                      "\\(src\\|href\\)=\"\\.\\./images/"
                      "\\1=\"/images/"
                      text)))
        text)
    text))

(add-to-list 'org-export-filter-final-output-functions #'my/add-post-tags-filter)
(add-to-list 'org-export-filter-final-output-functions #'my/rewrite-pretty-urls-filter)

(defun my/org-publish-to-html (plist filename pub-dir)
  "將 Org 匯出為 HTML；posts/ 下的文章改輸出為 <slug>/index.html。"
  (let ((out (org-html-publish-to-html plist filename pub-dir)))
    (if (and out (string-match-p "/posts/[^/]+\\.org\\'" (expand-file-name filename)))
        (let* ((slug (file-name-base filename))
               (target-dir (expand-file-name slug pub-dir))
               (target (expand-file-name "index.html" target-dir)))
          (make-directory target-dir t)
          (rename-file out target t)
          target)
      out)))

;; 網頁共用 <head>、頁首導覽列、頁尾
(defvar my/html-head
  (format "<meta name=\"description\" content=\"%s\">
<meta property=\"og:site_name\" content=\"%s\">
<meta property=\"og:type\" content=\"website\">
<link rel=\"icon\" type=\"image/svg+xml\" href=\"/favicon.svg\">
<link rel=\"alternate\" type=\"application/rss+xml\" title=\"%s RSS\" href=\"/rss.xml\">
<link rel=\"stylesheet\" href=\"/css/style.css\">
<link rel=\"stylesheet\" href=\"/css/htmlize.css\">"
          my/site-description my/site-title my/site-title))

(defvar my/html-preamble
  "<header class=\"site-header\">
  <nav>
    <a class=\"site-title\" href=\"/\">Code Apprentice</a>
    <div class=\"nav-links\">
      <a href=\"/tags/\">Tags</a>
      <a href=\"/rss.xml\">RSS</a>
    </div>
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
	 :exclude "tags/index\\.org"
	 :publishing-directory "./public"
	 :recursive t
	 :publishing-function my/org-publish-to-html
	 :language "zh-TW"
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
	 :sitemap-title ,my/site-title
	 :sitemap-sort-files anti-chronologically
	 :sitemap-format-entry my/sitemap-format-entry)

	("org-tags"
	 :base-directory "./org/tags"
	 :base-extension "org"
	 :publishing-directory "./public/tags"
	 :publishing-function org-html-publish-to-html
	 :language "zh-TW"
	 :with-toc nil
	 :section-numbers nil
	 :with-author nil
	 :with-date nil
	 :html-doctype "html5"
	 :html-html5-fancy t
	 :html-head ,my/html-head
	 :html-preamble ,my/html-preamble
	 :html-postamble ,my/html-postamble)

	("images"
	 :base-directory "./org/images"
	 :base-extension "png\\|jpg\\|jpeg\\|gif\\|svg\\|ico"
	 :publishing-directory "./public/images"
	 :recursive t
	 :publishing-function org-publish-attachment)

	("static"
	 :base-directory "./static"
	 :base-extension "css\\|png\\|jpg\\|jpeg\\|gif\\|svg\\|ico\\|txt\\|html"
	 :publishing-directory "./public"
	 :recursive t
	 :publishing-function org-publish-attachment)

	("blog" :components ("org-notes" "org-tags" "images" "static"))))

(defun my/xml-escape (str)
  "跳脫 XML 特殊字元。"
  (replace-regexp-in-string
   "&" "&amp;"
   (replace-regexp-in-string
    "<" "&lt;"
    (replace-regexp-in-string
     ">" "&gt;"
     (replace-regexp-in-string "\"" "&quot;" str)))))

(defun my/collect-posts ()
  "掃描 org/posts/*.org，回傳依日期新到舊排序的 alist 清單。"
  (let (posts)
    (dolist (file (directory-files "org/posts" t "\\.org\\'"))
      (with-temp-buffer
        (insert-file-contents file nil 0 2048)
        (let* ((case-fold-search t)
               (title (if (re-search-forward "^#\\+title:[ \t]+\\(.+\\)$" nil t)
                          (string-trim (match-string 1))
                        (file-name-base file)))
               (_ (goto-char (point-min)))
               (date-str (when (re-search-forward "^#\\+date:[ \t]+<\\([0-9-]+\\)" nil t)
                           (match-string 1)))
               (_ (goto-char (point-min)))
               (tags (when (re-search-forward "^#\\+filetags:[ \t]+\\(.+\\)$" nil t)
                       (split-string (string-trim (match-string 1)) ":" t)))
               (time (if date-str
                         (date-to-time (concat date-str " 00:00:00 +0800"))
                       (file-attribute-modification-time (file-attributes file))))
               (slug (file-name-base file)))
          (push `((title . ,title)
                  (date . ,(or date-str (format-time-string "%Y-%m-%d" time)))
                  (time . ,time)
                  (tags . ,tags)
                  (slug . ,slug)
                  (url . ,(format "%s/posts/%s/" my/site-url slug)))
                posts))))
    (sort posts (lambda (a b)
                  (time-less-p (alist-get 'time b) (alist-get 'time a))))))

(defun my/generate-tags-page (posts)
  "產生 org/tags/index.org。"
  (let ((tag-map (make-hash-table :test 'equal)))
    (dolist (post posts)
      (dolist (tag (alist-get 'tags post))
        (puthash tag (append (gethash tag tag-map) (list post)) tag-map)))
    (let ((tags (sort (hash-table-keys tag-map) #'string<)))
      (make-directory "org/tags" t)
      (with-temp-file "org/tags/index.org"
        (insert "#+title: Tags\n#+options: date:nil\n\n")
        (dolist (tag tags)
          (insert (format "* %s (%d)\n:PROPERTIES:\n:CUSTOM_ID: %s\n:END:\n"
                          tag (length (gethash tag tag-map)) tag))
          (dolist (post (gethash tag tag-map))
            (insert (format "- %s - [[file:../posts/%s.org][%s]]\n"
                            (alist-get 'date post)
                            (alist-get 'slug post)
                            (alist-get 'title post))))
          (insert "\n"))))))

(defun my/generate-rss (posts)
  "產生 public/rss.xml。"
  (let ((system-time-locale "C"))
    (with-temp-file "public/rss.xml"
      (insert "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"
              "<rss version=\"2.0\" xmlns:atom=\"http://www.w3.org/2005/Atom\">\n"
              "<channel>\n"
              (format "  <title>%s</title>\n" (my/xml-escape my/site-title))
              (format "  <link>%s/</link>\n" my/site-url)
              (format "  <description>%s</description>\n" (my/xml-escape my/site-description))
              "  <language>zh-TW</language>\n"
              (format "  <atom:link href=\"%s/rss.xml\" rel=\"self\" type=\"application/rss+xml\"/>\n" my/site-url))
      (dolist (post (seq-take posts 20))
        (let ((url (alist-get 'url post))
              (title (alist-get 'title post))
              (pub-date (format-time-string "%a, %d %b %Y %H:%M:%S %z" (alist-get 'time post))))
          (insert "  <item>\n"
                  (format "    <title>%s</title>\n" (my/xml-escape title))
                  (format "    <link>%s</link>\n" url)
                  (format "    <guid isPermaLink=\"true\">%s</guid>\n" url)
                  (format "    <pubDate>%s</pubDate>\n" pub-date)
                  "  </item>\n")))
      (insert "</channel>\n</rss>\n"))))

(defun my/generate-sitemap-xml (posts)
  "產生 public/sitemap.xml。"
  (with-temp-file "public/sitemap.xml"
    (insert "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"
            "<urlset xmlns=\"http://www.sitemaps.org/schemas/sitemap/0.9\">\n"
            (format "  <url>\n    <loc>%s/</loc>\n  </url>\n" my/site-url)
            (format "  <url>\n    <loc>%s/tags/</loc>\n  </url>\n" my/site-url))
    (dolist (post posts)
      (insert "  <url>\n"
              (format "    <loc>%s</loc>\n" (alist-get 'url post))
              (format "    <lastmod>%s</lastmod>\n" (alist-get 'date post))
              "  </url>\n"))
    (insert "</urlset>\n")))

;; 每次從命令列執行時強制重編或增量建置
(defun my/build-blog ()
  (let ((posts (my/collect-posts)))
    (when (file-directory-p "public/posts")
      (dolist (f (directory-files "public/posts" t "\\.html\\'"))
        (delete-file f)))
    (my/generate-tags-page posts)
    (org-publish "blog" t)
    (my/generate-rss posts)
    (my/generate-sitemap-xml posts)))

(defvar my/blog-root
  (file-name-directory (or load-file-name buffer-file-name default-directory))
  "部落格專案根目錄。")

(defun my/build-blog-batch ()
  "在獨立的乾淨 Emacs batch 程序中建置部落格（約 5 秒完成）。"
  (interactive)
  (let ((default-directory
         (or (locate-dominating-file default-directory "publish.el")
             my/blog-root)))
    (compile "emacs --batch --no-init-file --load publish.el --funcall my/build-blog")))
