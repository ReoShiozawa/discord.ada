# Discord_Adaへの貢献

[English](CONTRIBUTING.en.md)

issue、ドキュメント改善、テスト追加、bug fix、機能提案を歓迎します。
参加者は[行動規範](CODE_OF_CONDUCT.md)に従ってください。

## 最初に確認すること

1. 既存issueと[対応状況](docs/status.md)を確認してください。
2. セキュリティ問題は公開issueを作らず、[SECURITY.md](SECURITY.md)に従って
   報告してください。
3. 大きなAPI変更や新しい依存関係は、実装前にissueで合意を取ってください。

## 開発環境

- Alire 2.1以降
- Ada 2022対応GNAT
- OpenSSL
- GNU Make

```sh
alr build
alr exec -- gprbuild -P tests/discord_ada_tests.gpr
alr exec -- tests/bin/test_discord_ada
alr exec -- gprbuild -P examples/examples.gpr
```

変更を提出する前に、可能であればvalidation profileも確認してください。

```sh
alr build --validation
```

## 作業の進め方

1. repositoryをforkまたはcloneします。
2. 目的が分かる短いbranch名を作ります。
3. 変更範囲を小さく保ち、関連するテストと文書を同時に更新します。
4. 上記のbuildとtestを実行します。
5. pull request templateを埋め、互換性への影響を明記します。

依存関係のversion範囲は`alire.toml`で管理してください。
`alire/alire.lock`、`config/`、`obj/`、`lib/`、`bin/`は生成物であり、
commit対象ではありません。

## コーディング規約

- Ada 2022を使用します。
- indentationは空白3文字、原則79文字以内です。
- package名とファイル名は既存のGNAT命名規則に合わせます。
- 公開APIからAWSやGNATCOLLの型を漏らさないでください。
- Gateway callbackやprotected operationでは、blocking I/Oや重い処理を
  行わないでください。
- queueには上限を設け、taskの停止経路を必ず用意してください。
- Token、interaction token、Authorization headerを例外文やログへ含めないで
  ください。
- 未知のJSON fieldは原則無視し、必須field欠落にはpath付きDecode_Errorを
  使用します。

## テスト

bug fixには、修正前に失敗する再現テストを追加してください。外部サービスに
依存する挙動は、まずMockで決定的に検証します。実Discordテストは専用
application/guildを使用し、環境変数が設定されている場合だけ実行します。

## 文書

利用者向け文書は日本語版を正本とし、同じ変更に英語版も含めてください。
API名、command、file pathはbacktickで囲みます。実装済み・予定・未対応を
明確に区別してください。

## Pull request

pull requestには次を含めてください。

- 問題と解決方針
- 公開APIまたは互換性への影響
- 実行したテスト
- セキュリティ、並行処理、rate limitへの影響
- 関連issue

レビューで追加変更をお願いすることがあります。merge方法とrelease時期は
メンテナーが判断します。

## ライセンス

貢献を提出することで、その貢献をrepositoryの[MIT License](LICENSE)の下で
配布する権限があること、および同じライセンスで提供することに同意したものと
みなします。
