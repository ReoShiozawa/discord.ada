# セキュリティポリシー

[English](SECURITY.en.md)

## 対応version

正式release前はdefault branchの最新版だけを対象とします。正式release後は
この表を更新します。

| Version | 対応 |
|---|---|
| `0.1.0-dev` / default branch | 対応 |
| 古いcommit・fork | 対象外 |

## 脆弱性の報告

脆弱性、Token漏えい、TLS検証の欠陥、認証回避、rate limit回避、task/queueを
利用したDoSの可能性は、公開issueへ投稿しないでください。

GitHub repositoryの **Security → Report a vulnerability** からprivate
security advisoryを作成してください。機能が利用できない場合は、公開issueに
詳細を書かず「非公開の連絡手段が必要」とだけ記載してください。

報告には可能な範囲で次を含めてください。

- 影響を受けるversionまたはcommit
- 再現手順または最小コード
- 想定される影響
- 既知の回避策
- 報告者名を公開してよいか

7日以内の受領確認、14日以内の初期評価を目標とします。修正公開前の詳細共有は
必要最小限にしてください。

## Token漏えい

Discord Bot Tokenを漏えいした場合、このprojectへの報告より先にDiscord
Developer PortalでTokenを再生成してください。Git履歴からの削除だけでは
無効化されません。

## 対象外

- Discord自体や依存libraryの脆弱性で、このrepository固有の修正がないもの
- すでに無効化されたテスト用credential
- social engineering、spam、物理攻撃
