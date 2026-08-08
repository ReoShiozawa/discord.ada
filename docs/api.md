# APIガイド

[English](api.en.md)

この文書は主要な公開packageと基本的な利用フローを示します。すべての宣言は
`src/*.ads`を正としてください。

## Package構成

| Package | 役割 |
|---|---|
| `Discord.Client` | transport、REST、Gateway、Dispatchをまとめる高レベルAPI |
| `Discord.Cache` | 上限付きLRU User / Guild / Channel cache |
| `Discord.Commands` | application command定義、型付き引数、router |
| `Discord.Interactions` | interaction callback、defer、followup、original response編集 |
| `Discord.REST` | HTTP client、認証、rate limit、error分類 |
| `Discord.REST.*` | User、Channel、Message、Command、Interaction endpoint |
| `Discord.Gateway.Session` | Gateway接続状態、heartbeat、resume、stop |
| `Discord.Gateway.Dispatch` | 型付き/Raw handlerとworker pool |
| `Discord.Gateway.Intents` | Identifyに渡すIntent bit set |
| `Discord.Models.*` | User、Message、Channel、Guild、Interaction model |
| `Discord.Types.*` | Snowflake、timestamp、permission、optional |
| `Discord.JSON` | backend非依存のJSON value |
| `Discord.Transport.*` | HTTP/WebSocket interface、AWS、Mock |

## Client lifecycle

```text
Configure
   |
   v
Start ----> Wait_Until_Ready
   |              |
   |              v
   +-----------> Ready
                    |
                    v
                  Stop
```

`Run`は`Start`とREADY待機を行い、停止またはfatal errorまでblockingします。
UIや独自main loopがある場合は`Start`、`Wait_Until_Ready`、`Stop`を個別に
使用してください。

transport objectはClient内部で保持されます。テストでは`Configure`のoverloadへ
Mock transportを渡せます。

## Handler登録

handlerは`Start`の前に登録することを推奨します。

```ada
procedure On_Message
  (Event_Name : String;
   Item       : Discord.Models.Messages.Message);

Discord.Client.On_Message (App, On_Message'Access);
```

対応する登録procedure:

- `On_Message`
- `On_Guild`
- `On_Channel`
- `On_Interaction`
- `On_Ready`
- `On_Resumed`
- `On_Raw`
- `On_Error`

typed handlerとRaw handlerは同じイベントに対して両方呼ばれます。各呼び出しは
独立した例外境界を持ち、例外は`On_Error`へ通知されます。handlerの実行順序は
worker数が2以上の場合保証されません。順序が必要なら`Worker_Count => 1`を
指定するか、application側でsequenceを使って調停してください。

## Raw event

Raw handlerはevent name、`d`、sequence有無、sequence値を受け取ります。
未実装eventや追加fieldへ先行対応するときに使います。Raw JSON valueはhandlerの
外へ可変共有せず、必要な値をhandler内で取り出してください。

## REST API

`Discord.Client.REST_API`から低レベルREST clientへアクセスできます。

```ada
App : aliased Discord.Client.Client;

declare
   API : constant Discord.Client.REST_Client_Access :=
     Discord.Client.REST_API (App);
   Result : constant Discord.REST.Messages.Message_Result :=
     Discord.REST.Messages.Create_Message
       (API.all, Channel_Id => 123, Content => "hello");
begin
   if not Result.Success then
      --  Result.Error.Kind / Status / Discord_Code / Message
      null;
   end if;
end;
```

実際のSnowflakeは数値literalより`Discord.Types.Snowflakes.Parse`または
`Image`を使うと境界が明確になります。

## CommandsとInteractions

`Discord.Commands.Chat_Input_Command`、`User_Command`、`Message_Command`で
commandを定義します。`Value_Option`、`Subcommand_Option`、`Group_Option`を
組み合わせ、`Register_Guild`で開発用Guildに一括登録できます。

Gatewayの`On_Interaction` handler内で`Router.Dispatch`を呼び出すと、登録名に
応じてhandlerへ`Invocation`が渡ります。`String_Argument_Of`、
`Integer_Argument_Of`、`Boolean_Argument_Of`は値の欠落・型不一致・正常値を
区別するため、不正引数を安全に処理できます。

`Discord.Interactions.Reply`は即時応答、`Defer`はtype 5のdeferred応答、
`Edit_Original`はdeferred後の更新、`Followup`は追加messageに使用します。
`Reply_Invalid_Arguments`はephemeralな入力error応答です。componentとmodalは
それぞれ`Component_Router`と`Modal_Router`へcustom IDを登録して配送します。
`Selected_Values`と`Text_Input_Of`でpayloadを型付きに取得できます。autocomplete
は`Autocomplete_Router`へcommand名を登録して配送します。`Button`、
`String_Select`、`Text_Input_Component`、`Action_Row`でcomponent payloadを構築し、
`Autocomplete`でtype 8の候補responseを返します。

## Error

RESTはdiscriminated resultで成功・失敗を返します。transport設定不備や
Gateway lifecycleのfatal errorは`Discord.Errors`の例外になります。
Tokenはerror textへ含めない設計ですが、application側でもrequest payloadや
Authorization headerをそのままlogしないでください。

## Shutdown

`Discord.Client.Stop`はGateway sessionを先に停止し、その後Dispatch queueを
drainしてworkerを停止します。Clientはcontrolled typeなのでscope終了時にも
停止しますが、正常系では明示的に`Stop`を呼んでください。
