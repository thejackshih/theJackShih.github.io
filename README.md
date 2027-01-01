# Code Apprentice

Jack Shih 的個人部落格，使用 Emacs `org-publish` 建置並部署至 GitHub Pages。

## 目錄結構

- `org/posts/`：Org-mode 文章來源檔
- `org/images/`：文章圖片資源（建置時輸出至 `public/images/`）
- `static/`：靜態檔案（`css/`、`favicon.svg`、`robots.txt`、`404.html`）
- `publish.el`：`org-publish` 設定與 RSS / XML Sitemap / Tags 頁面產生腳本
- `default.nix`：固定版本的建置環境（`emacs-nox` + `htmlize` 與文章所需的語言 mode）
- `.github/workflows/org-publish.yaml`：GitHub Pages CI/CD 部署設定

## 本機建置

使用 Nix 環境執行完整建置（輸出至 `public/`）：

```sh
nix-shell --run "emacs --batch --no-init-file --load publish.el --funcall my/build-blog"
```

若已在 Emacs 內載入 `publish.el`，也可直接執行 `M-x my/build-blog-batch`。

本機預覽：

```sh
python3 -m http.server -d public 8000
```

## 部署

Push 至 `main` 分支時，GitHub Actions 會透過 `.github/workflows/org-publish.yaml` 自動在 Nix 環境建置並部署至 GitHub Pages。
