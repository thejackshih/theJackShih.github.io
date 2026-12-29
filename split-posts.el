;;; split-posts.el --- Split all-post.org into individual Org files -*- lexical-binding: t; -*-

(require 'org)
(require 'subr-x)

(defvar my/source-org-file "content-org/all-post.org")
(defvar my/output-dir "org/posts")

(defun my/transform-post-body (body)
  "將拆出的文章內文轉為純 Org-mode 格式。"
  (with-temp-buffer
    (insert body)
    (org-mode)

    ;; 1. 將標題向上提一階，並避開 #+begin_src 區塊
    (goto-char (point-min))
    (while (re-search-forward "^\\*\\(\\*+ \\)" nil t)
      (unless (org-in-src-block-p)
	(replace-match "\\1")))

    ;; 2. 轉換 @@hugo:[文字]({{<relref "slug">}})@@ -> [[file.slug.org][文字]]
    (goto-char (point-min))
    (while (re-search-forward
	    "@@hugo:\\[\\([^]]+\\)\\]({{<relref \"\\([^\"]+\\)\">}})@@"
	    nil t)
      (replace-match "[[file:\\2.org][\\1]]"))

    ;; 3. 轉換圖片路徑 [[/images/...]] -> [[file:../../static/images/...]]
    (goto-char (point-min))
    (while (re-search-forward "\\[\\[/images/\\([^]]+\\)\\]\\]" nil t)
      (replace-match "[[file:../../static/images/\\1]]"))
    (string-trim (buffer-string))))


(defun my/split-all-posts ()
  "讀取 `my/source-org-file' 並拆分輸出到 `my/output-dir'。"
  (make-directory my/output-dir t)
  (let ((count 0))
    (with-temp-buffer
      (insert-file-contents my/source-org-file)
      (org-mode)
      (org-map-entries
       (lambda ()
	 (let* ((title (org-get-heading t t t t))
		(tags (org-get-tags nil t))
		(slug (org-entry-get nil "EXPORT_FILE_NAME"))
		(date (org-entry-get nil "EXPORT_DATE"))
		(body-start (save-excursion
			      (org-end-of-meta-data t)
			      (point)))
		(body-end (save-excursion
			    (org-end-of-subtree t t)
			    (point)))
		(raw-body (buffer-substring-no-properties body-start body-end))
		(clean-body (my/transform-post-body raw-body))
		(out-file (expand-file-name (concat slug ".org") my/output-dir)))
	   (unless slug
	     (error "文章「%s」缺少 :EXPORT_FILE_NAME:" title))
	   (with-temp-file out-file
	     (insert (format "#+title: %s\n" title))
	     (when date
	       (insert (format "#+date: %s\n" date)))
	     (when tags
	       (insert (format "#+filetags: :%s:\n" (string-join tags ":"))))
	     (insert "\n" clean-body "\n"))
	   (setq count (1+ count))))
       "LEVEL=1"))
    (message "完成！共匯出 %d 篇文章至 %s" count my/output-dir)))

(my/split-all-posts)
