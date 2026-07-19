with Ada.Strings.Unbounded;
with AUnit.Assertions;
with Discord.JSON;
with Discord.REST;
with Discord.REST.Channels;
with Discord.REST.Commands;
with Discord.REST.Interactions;
with Discord.REST.Messages;
with Discord.REST.Routes;
with Discord.REST.Users;
with Discord.Transport.HTTP;
with Discord.Transport.HTTP.Mock;
with Discord.Transport.WebSocket;
with Discord.Transport.WebSocket.Mock;
with Discord.Types.Snowflakes;

package body Discord_Ada_Transport_Test is
   use type Discord.REST.Error_Kind;
   use type Discord.Transport.HTTP.Method;
   use type Discord.Transport.WebSocket.Event_Kind;
   use type Discord.Types.Snowflakes.Snowflake;

   User_JSON : constant String :=
     "{"
     & """id"":""80351110224678912"","
     & """username"":""Nelly"","
     & """discriminator"":""1337"","
     & """global_name"":null,"
     & """avatar"":null"
     & "}";

   Channel_JSON : constant String :=
     "{"
     & """id"":""123"","
     & """type"":0,"
     & """guild_id"":""456"","
     & """name"":""general"","
     & """parent_id"":null"
     & "}";

   Message_JSON : constant String :=
     "{"
     & """id"":""1000"","
     & """channel_id"":""123"","
     & """author"":" & User_JSON & ","
     & """content"":""hello"","
     & """timestamp"":""2026-07-17T00:00:00Z"","
     & """edited_timestamp"":null,"
     & """tts"":false,"
     & """mention_everyone"":false,"
     & """pinned"":false,"
     & """type"":0"
     & "}";

   HTTP : aliased Discord.Transport.HTTP.Mock.Transport;

   function HTTP_Response
     (Status      : Natural;
      Content     : String := "";
      Retry_After : String := "")
      return Discord.Transport.HTTP.Response
   is
      use Ada.Strings.Unbounded;
      Result : Discord.Transport.HTTP.Response;
   begin
      Result.Status := Status;
      Result.Content := To_Unbounded_String (Content);
      if Retry_After'Length > 0 then
         Discord.Transport.HTTP.Set_Header
           (Result.Headers, "Retry-After", Retry_After);
      end if;
      return Result;
   end HTTP_Response;

   overriding function Name (T : Test) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Discord_Ada Phase 2-6 transport and REST");
   end Name;

   overriding procedure Run_Test (T : in out Test) is
      pragma Unreferenced (T);

      use AUnit.Assertions;
      use Ada.Strings.Unbounded;

      REST : Discord.REST.Client;
      WS   : Discord.Transport.WebSocket.Mock.Transport;
   begin
      Discord.REST.Configure
         (REST,
         HTTP       => HTTP'Access,
         Token      => "secret-token",
         User_Agent => "Discord_Ada/tests",
         Base_URL   => "https://example.invalid/api/v10");

      HTTP.Enqueue (HTTP_Response (200, User_JSON));
      declare
         Result : constant Discord.REST.Users.User_Result :=
           Discord.REST.Users.Get_Current_User (REST);
         Request : constant Discord.Transport.HTTP.Request :=
           HTTP.Recorded_Request (1);
      begin
         Assert (Result.Success, "Get Current User must decode a user");
         Assert
           (Result.Item.Id
            = Discord.Types.Snowflakes.Parse ("80351110224678912"),
            "Get Current User returned the wrong user");
         Assert
           (Discord.Transport.HTTP.Get_Header
              (Request.Headers, "Authorization")
            = "Bot secret-token",
            "REST requests must use Bot authorization");
         Assert
           (To_String (Request.URL)
            = "https://example.invalid/api/v10/users/@me",
            "REST client must construct API v10 URLs");
      end;

      HTTP.Enqueue
        (HTTP_Response
           (401, "{""code"":0,""message"":""401: Unauthorized""}"));
      declare
         Result : constant Discord.REST.Result :=
           Discord.REST.Perform
             (REST, Discord.Transport.HTTP.HTTP_Get, "/users/@me");
      begin
         Assert (not Result.Success, "401 must not be successful");
         Assert
           (Result.Error.Kind = Discord.REST.Authentication_Failed,
            "401 must be classified as authentication failure");
      end;

      HTTP.Enqueue
        (HTTP_Response
           (429,
            "{""message"":""rate limited"",""retry_after"":0.001,"
            & """global"":false}",
            "0.001"));
      HTTP.Enqueue (HTTP_Response (204));
      declare
         Before : constant Natural := HTTP.Request_Count;
         Result : constant Discord.REST.Result :=
           Discord.REST.Perform
             (REST, Discord.Transport.HTTP.HTTP_Delete, "/channels/1");
      begin
         Assert (Result.Success, "429 must be retried");
         Assert
           (HTTP.Request_Count = Before + 2,
            "429 retry must perform exactly one scheduled retry");
      end;

      Assert
        (Discord.REST.Routes.Normalize
           (Discord.Transport.HTTP.HTTP_Delete,
            "/channels/123/messages/456")
         = "DELETE:/channels/{channel_id}/messages/{id}:channel=123",
         "route normalization must retain only the channel major parameter");

      Assert
        (Discord.REST.Mask_Token
           ("token=secret-token; again=secret-token", "secret-token")
         = "token=[REDACTED]; again=[REDACTED]",
         "token masking must redact every occurrence");

      HTTP.Clear;

      HTTP.Enqueue (HTTP_Response (200, User_JSON));
      declare
         Result : constant Discord.REST.Users.User_Result :=
           Discord.REST.Users.Get_Current_User (REST);
      begin
         Assert (Result.Success, "MVP 1 Get Current User failed");
      end;

      HTTP.Enqueue (HTTP_Response (200, Channel_JSON));
      declare
         Result : constant Discord.REST.Channels.Channel_Result :=
           Discord.REST.Channels.Get_Channel (REST, 123);
      begin
         Assert (Result.Success, "MVP 2 Get Channel failed");
      end;

      HTTP.Enqueue (HTTP_Response (200, Message_JSON));
      declare
         Result : constant Discord.REST.Messages.Message_Result :=
           Discord.REST.Messages.Create_Message (REST, 123, "hello");
      begin
         Assert (Result.Success, "MVP 3 Create Message failed");
      end;

      HTTP.Enqueue (HTTP_Response (200, Message_JSON));
      declare
         Result : constant Discord.REST.Messages.Message_Result :=
           Discord.REST.Messages.Edit_Message
             (REST, 123, 1_000, "edited");
      begin
         Assert (Result.Success, "MVP 4 Edit Message failed");
      end;

      HTTP.Enqueue (HTTP_Response (204));
      declare
         Result : constant Discord.REST.Result :=
           Discord.REST.Messages.Delete_Message (REST, 123, 1_000);
      begin
         Assert (Result.Success, "MVP 5 Delete Message failed");
      end;

      HTTP.Enqueue (HTTP_Response (200, "[" & Message_JSON & "]"));
      declare
         Result : constant Discord.REST.Messages.Message_List_Result :=
           Discord.REST.Messages.Get_Channel_Messages (REST, 123);
      begin
         Assert
           (Result.Success and then Natural (Result.Items.Length) = 1,
            "MVP 6 Get Channel Messages failed");
      end;

      HTTP.Enqueue (HTTP_Response (204));
      declare
         Result : constant Discord.REST.Result :=
           Discord.REST.Messages.Create_Reaction
             (REST, 123, 1_000, "wave:42");
      begin
         Assert (Result.Success, "MVP 7 Create Reaction failed");
      end;

      HTTP.Enqueue (HTTP_Response (204));
      declare
         Result : constant Discord.REST.Result :=
           Discord.REST.Messages.Delete_Own_Reaction
             (REST, 123, 1_000, "wave:42");
      begin
         Assert (Result.Success, "MVP 8 Delete Own Reaction failed");
      end;

      HTTP.Enqueue (HTTP_Response (200, "[]"));
      declare
         Commands : constant Discord.JSON.Value :=
           Discord.JSON.Create_Array;
         Result : constant Discord.REST.JSON_Result :=
           Discord.REST.Commands.Bulk_Overwrite_Guild_Commands
             (REST, 10, 20, Commands);
      begin
         Assert
           (Result.Success,
            "MVP 9 Bulk Overwrite Guild Commands failed");
      end;

      HTTP.Enqueue (HTTP_Response (204));
      declare
         Response : constant Discord.JSON.Value :=
           Discord.JSON.Create_Object;
         Result : constant Discord.REST.Result :=
           Discord.REST.Interactions.Create_Callback
             (REST, 30, "interaction-token", Response);
      begin
         Assert (Result.Success, "MVP 10 Interaction Callback failed");
      end;

      HTTP.Enqueue (HTTP_Response (200, Message_JSON));
      declare
         Response : constant Discord.JSON.Value :=
           Discord.JSON.Create_Object;
         Result : constant Discord.REST.Messages.Message_Result :=
           Discord.REST.Interactions.Edit_Original_Response
             (REST, 10, "interaction-token", Response);
      begin
         Assert
           (Result.Success,
            "MVP 11 Edit Original Interaction Response failed");
      end;

      HTTP.Enqueue (HTTP_Response (200, Message_JSON));
      declare
         Response : constant Discord.JSON.Value :=
           Discord.JSON.Create_Object;
         Result : constant Discord.REST.Messages.Message_Result :=
           Discord.REST.Interactions.Create_Followup
             (REST, 10, "interaction-token", Response);
      begin
         Assert (Result.Success, "MVP 12 Followup Message failed");
      end;

      Assert
        (HTTP.Request_Count = 12,
         "all twelve REST MVP operations must issue one request each");

      Discord.Transport.WebSocket.Mock.Connect
        (WS, "wss://gateway.discord.gg/?v=10&encoding=json");
      Discord.Transport.WebSocket.Mock.Send_Text (WS, "{""op"":1}");
      Discord.Transport.WebSocket.Mock.Enqueue
        (WS,
         (Kind       => Discord.Transport.WebSocket.Text_Message,
          Data       =>
            To_Unbounded_String
              ("{""op"":10,""d"":{""heartbeat_interval"":45000}}"),
          Close_Code => 0));

      declare
         Event     : Discord.Transport.WebSocket.Event;
         Available : Boolean;
      begin
         Discord.Transport.WebSocket.Mock.Poll
           (WS, Event, Available, Timeout => 0.0);
         Assert
           (Available
            and then Event.Kind
              = Discord.Transport.WebSocket.Text_Message,
            "WebSocket Hello must be available as raw text");
         Assert
           (Discord.Transport.WebSocket.Mock.Sent_Count (WS) = 1,
            "WebSocket text sends must pass through the transport");
      end;
   end Run_Test;
end Discord_Ada_Transport_Test;
