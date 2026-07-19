# 変更履歴

[English](CHANGELOG.en.md)

このprojectは[Semantic Versioning](https://semver.org/lang/ja/)を目標とし、
形式は[Keep a Changelog](https://keepachangelog.com/ja/1.1.0/)を参考にします。
開発版では公開APIが変更される可能性があります。

## [Unreleased]

### 追加

- Ada 2022 / Alire / AWS / GNATCOLL / AUnitのbuild環境
- Snowflake、timestamp、permission、optional、Gateway Intentの基本型
- JSON encode/decodeとpath付きdecode error
- User、Message、Channel、Guild、Interactionの最小model
- 抽象HTTP/WebSocket transport、AWS実装、Mock実装
- Bot認証、route正規化、rate limit観測、429 retry
- Message、Channel、Command、Interactionの主要REST endpoint
- Discord Gateway API v10のWSS接続
- Hello、Heartbeat/ACK、Identify、Ready、Resume、Invalid Session
- close code方針と再接続backoff
- 有界Dispatch queue、worker pool、型付き/Raw handler
- 高レベル`Discord.Client` API
- 日英のOSS公開文書とGitHub運用template

### 既知の制約

- 公開APIは未安定
- Gateway compression、sharding、cacheは未実装
- Command routerとcomponent/modalの高レベルAPIは未実装
- Windowsは未検証

正式なrelease tagはまだありません。
