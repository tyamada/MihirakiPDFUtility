# Repository Rules

## アプリ公開時の README・GitHub Pages 更新ルール

新しいバージョンのアプリが App Store で公開されたとき（または配信地域・対応言語が変更されたとき）は、以下を必ず実施する。

1. **README の更新**
   - `README.md` および `README_ja.md` の公開中バージョン、更新日、配信国・地域数、対応言語数・言語一覧を最新の公開状態へ更新する。
2. **GitHub Pages（`docs/`）の更新**
   - `docs/index*.html` 全言語ページの対応言語数・言語一覧や、必要に応じて `docs/support*.html`・`docs/privacy*.html` の記載を最新の公開状態へ統一する。
   - `python3 scripts/check_repository.py` を実行してエラーがないことを確認する。
3. **反映確認**
   - `origin/main` へプッシュ後、GitHub Actions の `pages-build-deployment` が成功し、公開中の GitHub Pages（`https://tyamada.github.io/MihirakiPDFUtility/`）に最新内容が反映されていることを確認する。
