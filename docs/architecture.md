# アーキテクチャ

[English](architecture.en.md)

## 設計目標

- Discord API固有の状態管理をtransport実装から分離する
- 公開APIからAWSとGNATCOLLの型を隠す
- Gateway callbackを短時間で返し、user handlerを別taskで実行する
- queue、payload、retryを有界にする
- Mockでnetwork非依存の決定的なテストを可能にする
- Tokenをerrorやlogへ含めない

## Layer

```text
Application
    |
Discord.Client
    +-- Discord.REST.* -------- Discord.Transport.HTTP
    |                               +-- AWS
    |                               +-- Mock
    |
    +-- Discord.Gateway.Session - Discord.Transport.WebSocket
    |                               +-- AWS
    |                               +-- Mock
    |
    +-- Discord.Gateway.Dispatch
            +-- Discord.Models.*
            +-- typed handlers
            +-- Raw handler
```

`Discord.JSON`がJSON backendの境界です。GNATCOLL.JSONはprivate partに留まり、
modelやapplicationから直接参照しません。

## REST

`Discord.REST.Client`はBot Token、User-Agent、base URL、rate-limit registryを
保持します。requestはroute keyへ正規化され、response headerからbucket状態を
更新します。現在のschedulerは保守的にrequestを直列化し、429はDiscordの
待機値に従って上限付きで再試行します。

endpoint packageはrequest構築とtyped decodeを担当します。HTTP transportは
AWS実装とMock実装を同じinterfaceの下で差し替えられます。

## Gateway transport

AWS WebSocket callbackはconnection state更新と128件の受信queueへの投入だけを
行います。別のPoll taskが`AWS.Net.WebSocket.Poll`と送信queueを担当します。
Gateway payloadはDiscordの制限に合わせ4096 bytesを超える場合に拒否します。

AWS 25.2がHTTP upgrade直後のframeをread bufferに残す場合があるため、
`AWS.Net.WebSocket.Discord_Ada_Bridge`がupgrade時点ですでに受信済みの入力だけ
をwrapperへ移します。その後は通常のAWS Poll処理へ戻ります。

## Gateway session

```text
Stopped
   |
Connecting --> Awaiting_Hello
                    |
             +------+------+
             |             |
         Identifying    Resuming
             |             |
             +------> Ready
                        |
                   Reconnecting
                        |
                    Connecting

any state --> Stopping --> Stopped
```

Session workerは次を直列に処理します。

- Helloとheartbeat interval
- 初回jitter、Heartbeat送信、ACK監視
- IdentifyまたはResumeの選択
- sequence、session ID、resume URLの保存
- Reconnect、Invalid Session、close code
- 上限付き指数backoff

ACKが次の送信期限までに到着しない場合、zombie connectionとして再接続します。
`Stop`はpollとbackoffを短いsliceで中断し、worker終了を待ちます。

## Dispatch

Sessionはopcode 0を`Event_Sinks.Sink`へ非blockingで提出します。Dispatchは
256件の有界queueと1〜8個のworker taskを持ちます。

```text
Gateway Session
      |
      v
bounded Dispatch queue
      |
      +--> Worker 1 --> typed handler --> Raw handler
      +--> Worker 2 --> typed handler --> Raw handler
      +--> ...
```

typed decodeまたはuser handlerの例外はevent単位で捕捉し、Error handlerへ
通知します。Raw handlerは既知・未知を問わずすべてのDispatchを受け取ります。
worker数が2以上のときhandler完了順は保証しません。

queue満杯時はGateway taskをblockingせずeventをdropし、counterを増やします。
applicationは処理量に合わせworker数を選ぶ必要があります。

## Shutdown順序

`Discord.Client.Stop`は次の順序で停止します。

1. Gateway Sessionへstopを要求する
2. WebSocketをcloseし、Session workerをjoinする
3. Dispatch queue末尾へworker分のshutdown itemを入れる
4. 既存eventをdrainし、Dispatch workerをjoinする

controlled typeのFinalizeも同じ処理を試みます。transportを外部注入する場合、
transport objectはClientより長く生存させてください。

## Shared state

connection state、queue、handler registry、rate-limit registryはprotected objectで
共有します。protected operation内ではnetwork I/O、delay、user codeを実行しません。

## Errorと秘密情報

- REST failureはdiscriminated resultで返す
- 設定不備とfatal Gateway failureは`Discord.Errors`の例外
- Token maskingは全出現箇所を置換
- Raw Interactionにはinteraction tokenが含まれ得るため、application側でlog禁止
- TLS証明書検証はdefaultで有効

## テスト

- core typeとJSONのunit test
- HTTP MockによるREST・429・header検証
- WebSocket MockによるREADY、Resume、ACK欠落、Stop検証
- Dispatch workerによるtyped/Raw配送と例外隔離
- 認証不要の実Gateway Hello probe

実Discordの認証付きテストはTokenが環境変数にある場合だけ手動実行します。

## 現在のtrade-off

- RESTを直列化して正しさを優先している
- event順序よりhandler throughputを優先できるworker pool
- 圧縮なしJSONで実装を単純化している
- cacheを持たず、受信objectをapplicationへ直接渡す

今後の課題は[対応状況](status.md)と[設計書](../discord_ada_design.md)を参照して
ください。
