# Discord_Ada パッケージ設計書

**文書版:** 0.1
**対象:** Discord API v10
**作成日:** 2026年7月16日
**仮パッケージ名:** `Discord_Ada`

---

## 1. 目的

AdaだけでDiscord Botを開発・実行できるクライアントライブラリを作成する。

本ライブラリは、次の機能を提供する。

- Discord HTTP APIへのアクセス
- Discord GatewayへのWebSocket接続
- Heartbeat、再接続、セッション再開
- Gatewayイベントの型付きデコード
- REST APIのレート制限管理
- Slash CommandおよびInteractionへの応答
- Adaのtask、protected objectを使った並行処理
- Bot開発者向けの高水準クライアントAPI

---

## 2. 「完全Ada」の定義

本設計における「完全Ada」は、次を意味する。

- Bot本体がAdaで書かれる
- Discordプロトコル処理がAdaで書かれる
- Python、JavaScript、Rustなどのサイドカープロセスを使わない
- HTTP、WebSocket、JSON、タスク管理をAdaパッケージから操作する

TLS処理についてはAda Web Serverが利用するOpenSSLに依存する。利用者が記述・操作するコードはAdaだけで完結するが、Pure AdaによるTLS実装は本プロジェクトの対象外とする。

---

## 3. 対象範囲

### 3.1 初期リリースに含める機能

- Bot Token認証
- HTTP API v10
- JSONエンコード・デコード
- Gateway JSONエンコーディング
- WebSocket接続
- Gateway opcode処理
- HeartbeatとHeartbeat ACK監視
- Identify
- Ready
- Resume
- Reconnect
- Invalid Session
- Gateway Intents
- Message Createイベント
- Interaction Createイベント
- メッセージ送信・編集・削除
- Slash Command登録と応答
- RESTレート制限
- 構造化ログ
- 単体テストとモック統合テスト

### 3.2 初期リリースに含めない機能

- Voice Gateway
- 音声UDP通信
- Opusエンコード
- ETFエンコーディング
- zstd圧縮
- OAuth2ユーザー認証
- Discord Social SDK
- Monetization APIの高水準ラッパー
- 全Discordリソースの完全実装

Voice機能は別接続、UDP、暗号化、音声コーデックが必要になるため、独立したサブプロジェクトとして扱う。

---

## 4. 技術スタック

### 4.1 言語とビルド環境

- Ada 2022
- GNAT
- Alire
- GPRbuild
- AUnit
- GNATcoverage

### 4.2 ライブラリ

| 用途 | 採用候補 |
|---|---|
| HTTP・HTTPS | Ada Web Server `AWS.Client` |
| WebSocket | `AWS.Net.WebSocket` |
| JSON | `GNATCOLL.JSON` |
| TLS | AWS経由のOpenSSL |
| タスク・同期 | Ada task、protected object |
| 時刻管理 | `Ada.Real_Time` |
| テスト | AUnit |

### 4.3 バージョン固定方針

依存関係の互換version範囲を`alire.toml`で管理し、各platform上でAlireが
解決する。生成されるlock fileはtoolchainなどのplatform依存情報を含むため、
repositoryでは追跡しない。

最新版を個別に強制せず、AWSとGNATCOLLの互換性が確認できる範囲を指定する。

---

## 5. 全体アーキテクチャ

```text
+----------------------------------------------------+
|                    Bot Application                 |
+----------------------------------------------------+
                         |
+----------------------------------------------------+
|                 Discord.Client                     |
|  Start / Stop / Event Registration / Commands      |
+----------------------------------------------------+
             |                         |
+--------------------------+  +-----------------------+
| Discord.Gateway          |  | Discord.REST          |
| Session / Heartbeat      |  | Routes / Rate Limits |
| Resume / Dispatch        |  | HTTP Requests         |
+--------------------------+  +-----------------------+
             |                         |
+--------------------------+  +-----------------------+
| Transport.WebSocket      |  | Transport.HTTP        |
+--------------------------+  +-----------------------+
             |                         |
             +------------+------------+
                          |
+----------------------------------------------------+
|         AWS / GNATCOLL.JSON / OpenSSL              |
+----------------------------------------------------+
```

各レイヤー間は抽象インターフェースで接続し、Discord固有処理とAWS固有処理を分離する。テスト時にはHTTP・WebSocketトランスポートをモックへ置き換える。

---

## 6. パッケージ構成

```text
Discord
├── Discord.Config
├── Discord.Errors
├── Discord.Logging
├── Discord.Types
├── Discord.Types.Optional
├── Discord.Types.Snowflakes
├── Discord.JSON
├── Discord.JSON.Decode
├── Discord.JSON.Encode
├── Discord.Models
│   ├── Users
│   ├── Guilds
│   ├── Channels
│   ├── Messages
│   ├── Interactions
│   └── Applications
├── Discord.Transport
│   ├── HTTP
│   └── WebSocket
├── Discord.Rate_Limits
├── Discord.REST
│   ├── Routes
│   ├── Channels
│   ├── Guilds
│   ├── Messages
│   ├── Commands
│   └── Interactions
├── Discord.Gateway
│   ├── Opcodes
│   ├── Close_Codes
│   ├── Intents
│   ├── Payloads
│   ├── Session
│   ├── Heartbeat
│   ├── Dispatch
│   └── Sharding
├── Discord.Cache
├── Discord.Commands
├── Discord.Client
└── Discord.Testing
```

---

## 7. 基本データ型

### 7.1 Snowflake

DiscordのIDは最大64ビットのSnowflakeである。ライブラリ内部では`Interfaces.Unsigned_64`を使用し、JSONとの境界では文字列として変換する。

```ada
package Discord.Types.Snowflakes is
   type Snowflake is new Interfaces.Unsigned_64;

   Invalid_Snowflake : constant Snowflake := 0;

   function Parse
     (Value : String)
      return Snowflake;

   function Image
     (Value : Snowflake)
      return String;

   function Created_At
     (Value : Snowflake)
      return Ada.Calendar.Time;
end Discord.Types.Snowflakes;
```

### 7.2 Optional値

Discordのフィールドには、Missing、Null_Value、Presentの3状態がある。

```ada
type Optional_State is
  (Missing, Null_Value, Present);

type Optional_String
  (State : Optional_State := Missing)
is record
   case State is
      when Present =>
         Value : Ada.Strings.Unbounded.Unbounded_String;
      when others =>
         null;
   end case;
end record;
```

### 7.3 未知フィールド

- 未知のJSONフィールドは無視する
- 必須フィールドの欠落はエラーにする
- enumの未知値は`Unknown`として保持する
- 必要に応じて元のJSONを`Raw_Data`として保持する

---

## 8. 並行処理設計

```text
Main Task
├── Gateway I/O Task
├── Gateway Session Task
├── Heartbeat Task
├── REST Scheduler Task
└── Dispatch Worker Task × N
```

### Gateway I/O Task

- `AWS.Net.WebSocket.Poll`の実行
- WebSocketフレーム受信
- Raw Event Queueへの投入
- 切断・通信エラーの通知

### Gateway Session Task

- opcode解析
- sequence番号保存
- Hello、Ready、Reconnect、Invalid Session処理
- IdentifyまたはResumeの選択
- セッション状態遷移

### Heartbeat Task

- heartbeat間隔保存
- 初回jitter
- sequence送信
- ACK確認
- ACK欠落時の再接続要求

### REST Scheduler Task

- REST要求受付
- routeとbucket管理
- 実行可能時刻まで待機
- HTTP要求実行
- 429再スケジュール
- global rate limit管理

### Dispatch Worker Task

- Raw Event Queueからイベント取得
- 型付きイベントへ変換
- ハンドラ実行
- ハンドラ例外隔離

共有状態はprotected objectで管理し、キューには必ず上限を設ける。

---

## 9. Gateway状態機械

```text
Stopped
   |
   v
Discovering_Gateway
   |
   v
Connecting
   |
   v
Awaiting_Hello
   |
   +----------+
   |          |
   v          v
Identifying  Resuming
   |          |
   +-----+----+
         |
         v
       Ready
         |
         v
   Reconnecting
         |
         +----> Connecting

任意の状態 ----> Stopping ----> Stopped
```

### 状態遷移規則

| 入力 | 現在状態 | 処理 |
|---|---|---|
| Hello | Awaiting_Hello | Heartbeat開始後、IdentifyまたはResume |
| Ready | Identifying | session情報を保存しReadyへ |
| Resumed | Resuming | Readyへ |
| Heartbeat ACK | 接続状態 | ACK済みに更新 |
| Reconnect | Ready | Resume可能として再接続 |
| Invalid Session true | Resuming | ランダム待機後Resume再試行 |
| Invalid Session false | 任意 | セッション破棄後Identify |
| 再接続可能close code | Ready | Resume |
| 再接続不可close code | 任意 | 停止または新規Identify |
| Token不正 | 任意 | 自動再接続せず停止 |

---

## 10. レート制限設計

### HTTPレート制限

次のヘッダーを読み取る。

- `X-RateLimit-Limit`
- `X-RateLimit-Remaining`
- `X-RateLimit-Reset`
- `X-RateLimit-Reset-After`
- `X-RateLimit-Bucket`
- `X-RateLimit-Global`
- `X-RateLimit-Scope`
- `Retry-After`

429応答では固定時間を埋め込まず、`Retry-After`または`retry_after`を使用する。

### Route Key

```text
POST:/channels/{channel_id}/messages:channel=123
DELETE:/channels/{channel_id}/messages/{message_id}:channel=123
PATCH:/guilds/{guild_id}:guild=456
```

### Gatewayレート制限

Gateway送信はtoken bucketで管理し、制御イベントは優先キューへ入れる。送信payloadは4096バイトを超えないことを送信前に検証する。

---

## 11. 公開API案

```ada
with Discord.Client;
with Discord.Gateway.Intents;
with Discord.Models.Messages;

procedure Example_Bot is
   Bot : Discord.Client.Client;
begin
   Discord.Client.Configure
     (Bot        => Bot,
      Token      => Discord.Client.Token_From_Environment,
      Intents    =>
        Discord.Gateway.Intents.Guilds
        or Discord.Gateway.Intents.Guild_Messages,
      User_Agent => "Discord_Ada/example");

   Discord.Client.Run (Bot);
end Example_Bot;
```

---

## 12. エラー設計

```text
Discord_Error
├── Configuration_Error
├── Authentication_Error
├── Transport_Error
│   ├── DNS_Error
│   ├── TLS_Error
│   ├── HTTP_Connection_Error
│   └── WebSocket_Error
├── HTTP_Error
├── Rate_Limit_Error
├── Encode_Error
├── Decode_Error
├── Gateway_Error
├── Session_Error
└── Queue_Overflow_Error
```

通常のHTTPエラーは判別レコードとして返し、設定不備や内部不変条件違反には例外を使用する。

---

## 13. セキュリティ設計

- Bot Tokenをソースコードへ埋め込まない
- 環境変数または秘密情報ストアから取得する
- Tokenをログ、例外、HTTPダンプへ出力しない
- Authorizationヘッダーをマスクする
- TLS証明書検証を無効化する設定は公開APIに置かない
- リダイレクト時にAuthorizationを別ホストへ転送しない
- JSONやWebSocketフレームにサイズ上限を設定する
- 再接続には指数バックオフとjitterを使用する

---

## 14. 実装フェーズ

### Phase 0: プロジェクト基盤

**実装内容**

- Alire crate作成
- Ada 2022設定
- `src`、`tests`、`examples`、`docs`作成
- AWS、GNATCOLL、AUnit依存追加
- Linux CI
- バージョン・ライセンス方針

**完了条件**

- Alireでビルドできる
- AUnitテストを実行できる
- CIが成功する
- 依存バージョンが固定されている

### Phase 1: 基本型とJSON基盤

**実装内容**

- Snowflake
- Optional・Nullable型
- Timestamp
- Permissions
- Gateway Intents
- enum変換
- JSON共通関数
- User、Channel、Messageの最小モデル

**完了条件**

- fixtureから主要モデルを解析できる
- 異常JSONでフィールドパス付きエラーを返す

### Phase 2: トランスポート抽象化

**実装内容**

- HTTP・WebSocketインターフェース
- AWS実装
- Mock実装
- request/response共通型
- タイムアウトとキャンセル

**完了条件**

- 公開APIにAWS型が露出しない
- モックだけで上位テストを実行できる

### Phase 3: HTTPコア

**実装内容**

- API v10 base URL
- AuthorizationとUser-Agent
- GET、POST、PUT、PATCH、DELETE
- JSON request/response
- HTTP status処理
- Discord error object
- Tokenマスク

**完了条件**

- `GET /users/@me`でBotユーザーを取得できる
- 認証エラーを分類できる
- ログにTokenが出ない

### Phase 4: RESTレート制限

**実装内容**

- Route正規化
- Major parameter抽出
- Bucket registry
- 429処理
- Global rate limit
- Request queue
- 同一bucket内の順序保証

**完了条件**

- 429をbusy loopせず処理できる
- 同一bucketの要求を安全に直列化できる

### Phase 5: REST API MVP

**実装順**

1. Get Current User
2. Get Channel
3. Create Message
4. Edit Message
5. Delete Message
6. Get Channel Messages
7. Create Reaction
8. Delete Own Reaction
9. Bulk Overwrite Guild Commands
10. Interaction Callback
11. Edit Original Interaction Response
12. Followup Message

**完了条件**

- メッセージを送信・編集・削除できる
- Guild Slash Commandを登録できる
- Interactionへ応答できる

### Phase 6: WebSocketトランスポート

**実装内容**

- AWS WebSocketラッパー
- WSS接続
- text frame送受信
- Poll task
- close code取得
- 受信・送信キュー
- フレームサイズ制限
- エラー分類

初期実装は`v=10&encoding=json`、圧縮なしとする。

**完了条件**

- Gatewayへ接続できる
- HelloをRaw JSONとしてキューへ渡せる
- WebSocketコールバック内で重い処理をしない

### Phase 7: Gatewayセッション

**実装内容**

- Gateway URL取得
- Hello
- HeartbeatとACK
- Identify
- Ready
- sequence・session ID保存
- Resume、Resumed
- Reconnect
- Invalid Session
- close code判定
- 再接続バックオフ

**完了条件**

- Readyまで到達できる
- 切断後にResumeできる
- ACK欠落を検出できる
- Stopで全taskを終了できる

### Phase 8: イベント配送とClient API

**実装内容**

- Dispatch判定
- Message・Guild・Channelイベント
- Interaction Create
- Ready・Resumed
- 型付きハンドラ
- Raw Eventハンドラ
- Worker pool
- ハンドラ例外隔離

**完了条件**

- Message Createを型付きで受信できる
- Interaction Createを受信できる
- ハンドラ例外でGateway taskが停止しない
- 未実装イベントをRaw JSONで取得できる

### Phase 9: CommandsとInteractions

**実装内容**

- Chat Input、User、Message Command
- Command OptionとGroup
- Autocomplete
- Button、Select Menu、Modal
- Deferred・Ephemeral Response
- Followup
- Command router
- 型付き引数取得

**完了条件**

- `/ping`を登録して応答できる
- Deferred Response後に結果を編集できる
- 不正引数へ安全に応答できる

### Phase 10: キャッシュ、圧縮、Sharding

**実装内容**

- User/Guild/Channel cache
- LRU
- Shard manager
- Get Gateway Bot
- Identify concurrency
- shard別session
- zlib-stream
- メトリクス
- graceful shutdown

**完了条件**

- 複数shardを独立して再接続できる
- shard単位でResumeできる
- キャッシュ上限を設定できる

### Phase 11: 安定化と公開

**実装内容**

- APIドキュメント
- チュートリアル
- サンプルBot
- セキュリティ・互換性ポリシー
- 負荷・長時間接続試験
- GNATcoverage
- Alire公開用manifest

**完了条件**

- taskリークがない
- 切断、429、異常JSON試験が成功する
- 公開APIにAWSやGNATCOLL固有型が露出しない
- Coreのstatement coverageが80%以上
- Alireから取得・ビルドできる

---

## 15. Privileged Intents方針

初期サンプルは可能な限り`MESSAGE_CONTENT`を必要としないSlash Command方式にする。

- `GUILD_PRESENCES`
- `GUILD_MEMBERS`
- `MESSAGE_CONTENT`

利用者が有効化していないPrivileged Intentを自動的に追加しない。

---

## 16. テスト戦略

### 単体テスト

- Snowflake
- Timestamp
- Optional値
- JSONデコード・エンコード
- enum変換
- route正規化
- bucket key
- rate-limit計算
- opcode
- close code
- Gateway状態遷移

### モック統合テスト

- HTTP APIモック
- Gateway WebSocketモック
- 429応答
- 遅延レスポンス
- 不正JSON
- Heartbeat ACK欠落
- Reconnect
- Invalid Session
- close code別の切断

### 実Discordテスト

専用テストApplicationとGuildを使用し、環境変数が設定された場合だけ実行する。

### 負荷・耐久テスト

- 大量イベント
- 大量REST要求
- キュー飽和
- 長時間接続
- 繰り返し再接続
- 複数shard
- 遅いハンドラ
- JSON最大サイズ
- メモリ使用量

---

## 17. リリース計画

### 0.1.0

基本型、JSON、HTTP、メッセージ送信。

### 0.2.0

WebSocket、Hello、Heartbeat、Identify、Ready。

### 0.3.0

Resume、Reconnect、イベント配送、Message Create。

### 0.4.0

RESTレート制限、Interaction、Slash Commands。

### 0.5.0

キャッシュ、REST endpoint追加、multipartファイル送信。

### 0.9.0

Sharding、Gateway圧縮、API安定化、負荷試験。

### 1.0.0

公開API安定、ドキュメント完成、Alire公開、長時間運用試験完了。

---

## 18. 最終受け入れ条件

1. AdaだけでBotアプリケーションを記述できる
2. Gatewayへ接続してReadyを受信できる
3. Heartbeat ACK欠落を検出できる
4. 切断後にResumeできる
5. Resume不能時にIdentifyへ戻れる
6. HTTPレート制限を自動処理できる
7. Gateway送信制限を超えない
8. Slash Commandを登録・処理できる
9. メッセージを送信・編集・削除できる
10. 未知のJSONフィールドで停止しない
11. Tokenがログへ出力されない
12. ユーザーハンドラ例外で内部taskが停止しない
13. 全taskを正常終了できる
14. モック環境だけで主要障害を再現できる
15. Alireから取得、ビルド、テストできる
