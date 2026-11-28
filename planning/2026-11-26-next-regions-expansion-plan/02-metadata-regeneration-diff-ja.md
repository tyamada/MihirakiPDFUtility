# ストア原稿の再生成差分判定（2026-11-29 JST）

隔離先で9言語・地域を再生成し、出力を現行の作業コピーとバイト比較した。差分は20件。診断段落は9言語・地域の3形式（計27ファイル）で一致し、保持期間は14日。以下は採否の整理であり、生成物は原稿に反映していない。

## ファイル別判定

| ファイル | 判定 | 根拠・取り込める部分 |
|---|---|---|
| `AppStoreConnect/METADATA_SUMMARY.md` | 現行ファイル基準の集計のみ候補 | 生成された文字数はAndroid由来の説明文に対応する。現行の名称・キーワード・説明から再集計する。 |
| `AppStoreConnect/metadata/de-DE/description.txt` | 現行を維持 | 画像フォルダ・サンプル説明が消え、ChromeOSの説明が混入。 診断段落はすでに一致。 |
| `AppStoreConnect/metadata/de-DE/release_notes.txt` | 現行を維持 | 1.0.5（8）同期時の文面。独・仏・伊・繁体字UI、ヘルプ・購入復元、サンプル一覧とオフライン、詳細表示とPDF版保持。 生成側は初版文。 |
| `AppStoreConnect/metadata/en-US/description.txt` | 現行を維持 | 画像フォルダ・サンプル・応援アイコンの説明が消え、iPad向け説明がMac込みに変わる。 診断段落はすでに一致。 |
| `AppStoreConnect/metadata/en-US/release_notes.txt` | 現行を維持 | 1.0.5（8）同期時の文面。独・仏・伊・日UI、ヘルプ・購入復元、PDF版とページ順の保持、表示名の統一。 生成側は初版文。 |
| `AppStoreConnect/metadata/fr-FR/description.txt` | 現行を維持 | 画像フォルダ・サンプル・応援アイコンの詳細が消え、ChromeOSの説明が混入。 診断段落はすでに一致。 |
| `AppStoreConnect/metadata/fr-FR/release_notes.txt` | 現行を維持 | 1.0.5（8）同期時の文面。仏・独・伊・繁体字UI、ヘルプ・購入復元、サンプル一覧とオフライン、詳細表示とPDF版保持。 生成側は初版文。 |
| `AppStoreConnect/metadata/it/description.txt` | 現行を維持 | 画像フォルダ・サンプル・応援アイコンの説明が消え、ChromeOSと英語の見出しが混入。 診断段落はすでに一致。 |
| `AppStoreConnect/metadata/it/name.txt` | 現行を維持 | イタリア語の現行名「Mihiraki: PDF Utility」を維持。生成側は旧表記「MihirakiPDFUtility」。 |
| `AppStoreConnect/metadata/it/release_notes.txt` | 現行を維持 | 1.0.5（8）同期時の文面。伊・独・仏・繁体字UI、ヘルプ・購入復元、サンプル一覧とオフライン、詳細表示とPDF版保持。 生成側は初版文。 |
| `AppStoreConnect/metadata/ja/description.txt` | 現行を維持 | 画像フォルダ・サンプル・応援アイコンの説明が消え、iPad向け説明がMac込みに変わる。 診断段落はすでに一致。 |
| `AppStoreConnect/metadata/ja/keywords.txt` | 現行を維持 | 日本語は現行97 UTF-8バイト、生成113バイト。App Store Connectの100バイト上限を超える。 |
| `AppStoreConnect/metadata/ja/release_notes.txt` | 現行を維持 | 1.0.5（8）同期時の文面。独・仏・伊・日UI、ヘルプ・購入復元、PDF版とページ順の保持、表示名の統一。 生成側は初版文。 |
| `AppStoreConnect/metadata/ko/description.txt` | 現行を維持 | 画像フォルダ・サンプル・応援アイコンの説明が消え、ChromeOSの説明が混入。 診断段落はすでに一致。 |
| `AppStoreConnect/metadata/ko/release_notes.txt` | 現行を維持 | 1.0.5（8）同期時の文面。独・仏・伊・日UI、ヘルプ・購入復元、PDF版とページ順の保持、表示名の統一。 生成側は初版文。 |
| `AppStoreConnect/metadata/zh-HK/description.txt` | 現行を維持 | 香港向け説明、画像フォルダ、サンプル、応援アイコンの詳細が失われ、ChromeOSの説明が混入。 診断段落はすでに一致。 |
| `AppStoreConnect/metadata/zh-Hans/description.txt` | 現行を維持 | 画像フォルダ・サンプル・応援アイコンの説明が消え、ChromeOSおよびAndroid原稿の管理用見出しが混入。 診断段落はすでに一致。 |
| `AppStoreConnect/metadata/zh-Hant/description.txt` | 現行を維持 | 台湾向け説明、画像フォルダ、サンプル、応援アイコンの詳細が失われ、ChromeOSの説明が混入。 診断段落はすでに一致。 |
| `AppStoreConnect/metadata/zh-Hant/release_notes.txt` | 現行を維持 | 1.0.5（8）同期時の文面。独・仏・伊・日UI、ヘルプ・購入復元、PDF版とページ順の保持、表示名の統一。 生成側は初版文。 |
| `store_listing/METADATA_SUMMARY.md` | 説明欄の文字数のみ取り込み可 | 生成された9件の説明文字数は現行 store_listing/metadata の本文に一致。名称等の列はここでは採用判定の対象外。 |

## 更新履歴の扱い

7件はローカル履歴 `48590fc`（iOS 1.0.5（8）同期）で更新された。独・仏・伊と日・米英・韓・台湾向け繁体字では強調点が異なるため、将来の版向けに揃える場合は対象ビルドの変更点を確定してから編集する。香港向け繁体字と簡体字の初版文は今回の差分20件には含まれない。現在のApp Store Connect掲載値の照会は今回の対象外。

## 次回の再生成で保護する項目

- AppStoreConnect側の手修正済み説明、版別更新履歴、イタリア語表示名、日本語キーワードを維持する。現行の診断段落の引き継ぎは継続する。
- 概要の説明文字数は各概要が属するディレクトリの現行ファイルから算出する。キーワードはUTF-8バイトで集計・検証する。
- 生成される旧版ベースの説明や初版文を一括反映しない。今回の判断で文案を取り込める差分はなく、機械集計の更新だけが候補。

[Appleのプラットフォームバージョン情報](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information/)

母語話者の校閲は保留。原稿、生成スクリプト、ステージ、配信・価格・設定は変更していない。コミット・push・Web公開・提出なし。

## 生成スクリプト修正後の再確認

Android原稿の再取り込みをやめ、各ディレクトリの現行原稿から概要表を算出する方式へ変更した。App Store Connect用の説明、版別更新履歴、イタリア語表示名、日本語キーワードは原稿ファイルに保存した値を維持する。`store_listing` の統合原稿は同ディレクトリの分割原稿から生成する。

隔離先で2回実行し、初回に差が出たのは概要表2件のみ。概要表を反映したあとに再生成すると全出力が一致した。両ディレクトリの概要表18行を検証し、App Store Connect側に113バイトの日本語キーワードを入れた隔離テストでは、出力前にエラー終了したことを確認した。
