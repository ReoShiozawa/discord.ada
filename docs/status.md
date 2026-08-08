# 対応状況

[English](status.en.md)

最終更新: 2026-07-21

## 成熟度

`0.1.0-dev`は開発版です。主要なREST/Gateway基盤は動作しますが、公開APIの
互換性はまだ保証しません。production利用ではcommitまたはversionを固定し、
専用Discord applicationで検証してください。

## 実装済み

| 領域 | 状況 |
|---|---|
| 基本型 | Snowflake、timestamp、permission、optional、Gateway Intent |
| JSON | encode/decode、field path付きerror、未知fieldの無視 |
| HTTP | AWS/OpenSSL、抽象interface、Mock |
| REST | Bot認証、User-Agent、主要Message/Channel/Command/Interaction操作 |
| Rate limit | route正規化、bucket観測、global/route待機、429 retry |
| WebSocket | AWS WSS、抽象interface、Mock、有界送受信queue |
| Gateway session | Hello、Heartbeat/ACK、Identify、Ready、Resume、再接続 |
| Dispatch | 256件queue、1〜8 worker、型付き/Raw handler、例外隔離 |
| Client | Configure、Start、Run、Stop、handler登録、REST accessor |
| Resource cache | thread-safe上限付きLRU User / Guild / Channel cache、Client accessor |
| Metrics | Gateway状態・再接続、Dispatch、cacheの読み取り専用snapshot |
| Commands / Interactions | command定義・group・subcommand、autocomplete、button/select/modal、型付き引数、router、応答編集 |
| テスト | AUnit、HTTP/Gateway Mock、実Gateway Hello probe |

## 型付きGatewayイベント

- `READY`
- `RESUMED`
- `MESSAGE_CREATE`
- `GUILD_CREATE` / `GUILD_UPDATE` / `GUILD_DELETE`
- `CHANNEL_CREATE` / `CHANNEL_UPDATE` / `CHANNEL_DELETE`
- `INTERACTION_CREATE`

その他のDispatchはRaw handlerで取得できます。

## 未実装または限定対応

- 一部のDiscord command option型、entity解決、component layoutの高レベル検証は限定対応
- Gateway compression
- shardingとIdentify concurrency調停
- cacheはUser / Guild / Channelのみ。Message cache、entity解決、cache persistenceは未実装
- audit logを含む完全なREST endpoint
- Discord objectの全field
- voice gateway
- webhook server
- metrics/logging backend
- Windowsのbuild/runtime検証

## Platform

| Platform | 状況 |
|---|---|
| Linux x86-64 | GitHub Actionsでbuild/test |
| macOS aarch64 | 主要開発・実Gateway Hello確認 |
| macOS x86-64 | 未検証 |
| Windows | 未対応扱い |

## API安定性

`0.x`期間中はpackage名、record field、handler signatureが変更される可能性が
あります。削除・変更は[CHANGELOG.md](../CHANGELOG.md)へ記録します。安定化後は
Semantic Versioningに従います。

## 次の開発境界

設計書Phase 9のMVPは完了しました。次はPhase 10のcache、Gateway compression、
shardingとIdentify concurrency調停へ進みます。
