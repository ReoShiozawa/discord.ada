# Discord_Ada

[English](README.en.md)

Discord API v10のHTTP APIとGatewayを扱う、非公式のAda 2022クライアント
ライブラリです。

> [!IMPORTANT]
> 現在は`0.1.0-dev`の開発版です。APIは安定化前であり、互換性を壊す変更が
> 入る可能性があります。本番環境ではバージョンを固定し、変更履歴を確認して
> ください。

## 特長

- Snowflake、RFC 3339 timestamp、permission、Gateway Intentの型
- Missing / Null / Presentを区別するoptional値
- 公開APIからGNATCOLL型を隠したJSON境界
- AWS/OpenSSLを使ったHTTPS・WSS transport
- 差し替え可能なHTTP/WebSocket interfaceと決定的なMock
- Bot認証、エラー分類、token masking、route単位のrate limit管理
- Message、Channel、Command、Interaction向けの主要REST操作
- Hello、Heartbeat/ACK、Identify、Ready、Resume、再接続のGateway session
- 有界キューとworker poolによる型付き・Rawイベント配送
- ハンドラ例外の隔離と高レベル`Discord.Client` API
- Slash Commandの宣言・group/subcommand・型付き引数とrouter
- 即時・ephemeral・deferred・followup Interaction応答
- component / modalのcustom ID routerとSelect値・text inputの型付き取得
- autocomplete routerとbutton / Select Menu / modal text inputのpayload builder
- Gateway eventから更新される上限付きLRU User / Guild / Channel cache

実装済み範囲と制約は[対応状況](docs/status.md)を参照してください。

## 必要環境

- macOSまたはLinux
- Alire 2.1以降
- Ada 2022対応GNAT
- OpenSSLとGNU Make

依存関係の互換version範囲は`alire.toml`で管理され、各platform上でAlireが
解決します。生成される`alire/alire.lock`はplatform依存情報を含むため、
repositoryでは追跡しません。TLS証明書検証は有効で、`SSL_CERT_FILE`または
OSの既知のCA bundleを使用します。

## ビルド

```sh
alr build
```

検証用profileでビルドする場合:

```sh
alr build --validation
```

## 別のAlireプロジェクトから使う

Alire Indexへの公開前は、ローカルcheckoutまたはGit URLをpinして利用できます。

```sh
alr with discord_ada --use=../discord.ada
```

公開後は次の形式を予定しています。

```sh
alr with discord_ada
```

## 最小構成

```ada
with Discord.Client;
with Discord.Gateway.Intents;

procedure Bot is
   use type Discord.Gateway.Intents.Intent_Set;
   App : Discord.Client.Client;
begin
   Discord.Client.Configure
     (App,
      Token      => Discord.Client.Token_From_Environment,
      Intents    =>
        Discord.Gateway.Intents.Guilds
        or Discord.Gateway.Intents.Guild_Messages,
      User_Agent => "my-bot/0.1");

   Discord.Client.Run (App);
end Bot;
```

型付きMessage Createハンドラの登録例は
[minimal_bot.adb](examples/minimal_bot.adb)と
[minimal_bot_handlers.adb](examples/minimal_bot_handlers.adb)にあります。

Message本文を受け取る場合は`Message_Content` Intentを指定し、必要に応じて
Discord Developer Portalでも有効化してください。privileged intentを無断で
指定するとGatewayから切断されます。

## Slash CommandとInteraction

`Discord.Commands`でcommand payloadを構築し、`Register_Guild`で開発用Guildへ
一括登録できます。`Router`は`On_Interaction` handlerから呼び出します。

```ada
Ping : Discord.Commands.Definition :=
  Discord.Commands.Chat_Input_Command ("ping", "Reply with pong");
Router : Discord.Commands.Router;

Discord.Commands.Register (Router, "ping", Handle_Ping'Access);
--  On_Interaction内:
Handled := Discord.Commands.Dispatch (Router, API.all, Interaction);
```

handlerでは`String_Argument_Of`、`Integer_Argument_Of`、
`Boolean_Argument_Of`が`Argument_Missing`、`Argument_Invalid`、
`Argument_Present`を区別します。不正入力には
`Discord.Interactions.Reply_Invalid_Arguments`でephemeral応答できます。
時間のかかる処理では先に`Defer`し、`Edit_Original`で結果を編集してください。
componentとmodalは、それぞれ`Component_Router`と`Modal_Router`へcustom IDを
登録して`Dispatch`します。componentは`Selected_Values`、modalは`Text_Input_Of`で
payloadを安全に取得できます。

## テスト

```sh
alr exec -- gprbuild -P tests/discord_ada_tests.gpr
alr exec -- tests/bin/test_discord_ada
```

テストではREST、429 retry、Gateway READY、Resume、Heartbeat ACK欠落、
型付きDispatch、Raw event、ハンドラ例外隔離をMockで検証します。

認証不要のGateway疎通確認:

```sh
alr exec -- gprbuild -P examples/examples.gpr
alr exec -- examples/bin/gateway_transport_probe
```

認証付きREADY確認:

```sh
DISCORD_BOT_TOKEN='...' alr exec -- examples/bin/gateway_session_probe
```

実Bot:

```sh
DISCORD_BOT_TOKEN='...' alr exec -- examples/bin/minimal_bot
```

## トークンとセキュリティ

- Bot Tokenをソース、ログ、issue、テストfixtureへ保存しないでください。
- Tokenは`DISCORD_BOT_TOKEN`などの環境変数から渡してください。
- 誤って公開したTokenは、履歴から消すだけでなくDeveloper Portalで直ちに
  再生成してください。
- 脆弱性は公開issueではなく[セキュリティポリシー](SECURITY.md)に従って
  報告してください。

## ドキュメント

| 文書 | 内容 |
|---|---|
| [対応状況](docs/status.md) | 実装済み機能、未実装機能、安定性 |
| [APIガイド](docs/api.md) | 主要packageと利用フロー |
| [アーキテクチャ](docs/architecture.md) | task、queue、transport、状態管理 |
| [依存関係](docs/dependencies.md) | 依存componentとlicenseの扱い |
| [設計書](discord_ada_design.md) | 全体設計と開発phase |
| [変更履歴](CHANGELOG.md) | リリースごとの変更 |
| [貢献ガイド](CONTRIBUTING.md) | 開発環境、規約、pull request |
| [リリース手順](docs/releasing.md) | 公開前確認とAlire登録 |
| [文書一覧](docs/index.md) | 日英の全文書 |

英語版は各文書からリンクしています。

## サポート範囲

CIはLinux、主要開発環境はmacOSです。Windows、Gateway圧縮、sharding、
完全なDiscord object modelは現時点で保証していません。詳細は
[対応状況](docs/status.md)を参照してください。

## 貢献

issueやpull requestを歓迎します。作業前に[CONTRIBUTING.md](CONTRIBUTING.md)
と[CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md)を確認してください。

## ライセンス

Copyright (c) 2026 ReoShiozawa

MIT Licenseで公開します。全文は[LICENSE](LICENSE)を参照してください。

## 非公式プロジェクトについて

Discord_AdaはDiscord Inc.による公式製品ではなく、同社との提携・承認関係は
ありません。Discordおよび関連する名称・商標は各権利者に帰属します。
