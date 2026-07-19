with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with AUnit.Assertions;
with Discord.Gateway.Close_Codes;
with Discord.Gateway.Discovery;
with Discord.Gateway.Intents;
with Discord.Gateway.Opcodes;
with Discord.Gateway.Payloads;
with Discord.Gateway.Session;
with Discord.JSON;
with Discord.REST;
with Discord.Transport.HTTP;
with Discord.Transport.HTTP.Mock;
with Discord.Transport.WebSocket;
with Discord.Transport.WebSocket.Mock;

package body Discord_Ada_Gateway_Test is
   use type Discord.Gateway.Close_Codes.Close_Action;
   use type Discord.Gateway.Opcodes.Opcode;
   use type Discord.Gateway.Session.Session_State;

   HTTP     : aliased Discord.Transport.HTTP.Mock.Transport;
   Ready_WS : aliased Discord.Transport.WebSocket.Mock.Transport;
   ACK_WS   : aliased Discord.Transport.WebSocket.Mock.Transport;

   function Text_Event (Document : String)
      return Discord.Transport.WebSocket.Event
   is
     ((Kind       => Discord.Transport.WebSocket.Text_Message,
       Data       => Ada.Strings.Unbounded.To_Unbounded_String (Document),
       Close_Code => 0));

   function Count_Opcode
     (Socket : Discord.Transport.WebSocket.Mock.Transport;
      Op     : Discord.Gateway.Opcodes.Opcode)
      return Natural
   is
      Count : Natural := 0;
   begin
      for Index in 1 .. Discord.Transport.WebSocket.Mock.Sent_Count (Socket)
      loop
         if Discord.Gateway.Payloads.Decode
           (Discord.Transport.WebSocket.Mock.Sent_Message (Socket, Index)).Op
           = Op
         then
            Count := Count + 1;
         end if;
      end loop;
      return Count;
   end Count_Opcode;

   overriding function Name (T : Test) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Discord_Ada Phase 7 Gateway session");
   end Name;

   overriding procedure Run_Test (T : in out Test) is
      pragma Unreferenced (T);
      use AUnit.Assertions;
      use Ada.Strings.Unbounded;
   begin
      Assert
        (Discord.Gateway.Opcodes.From_Integer (10)
           = Discord.Gateway.Opcodes.Hello,
         "opcode 10 must decode as Hello");
      Assert
        (Discord.Gateway.Close_Codes.Action_For (4_004)
           = Discord.Gateway.Close_Codes.Stop,
         "authentication failure must stop reconnect attempts");
      Assert
        (Discord.Gateway.Close_Codes.Action_For (4_009)
           = Discord.Gateway.Close_Codes.Reconnect_And_Identify,
         "session timeout must start a new session");

      declare
         Identify : constant Discord.Gateway.Payloads.Payload :=
           Discord.Gateway.Payloads.Decode
             (Discord.Gateway.Payloads.Identify
                ("test-token", Discord.Gateway.Intents.Guilds));
      begin
         Assert
           (Identify.Op = Discord.Gateway.Opcodes.Identify,
            "Identify payload must use opcode 2");
         Assert
           (Discord.JSON.As_String
              (Discord.JSON.Field (Identify.Data, "token")) = "test-token",
            "Identify payload must contain the bot token");
      end;

      HTTP.Clear;
      HTTP.Enqueue
        ((Status  => 200,
          Content => To_Unbounded_String
            ("{""url"":""wss://gateway.discord.gg""," &
             """shards"":2," &
             """session_start_limit"":{" &
             """total"":1000,""remaining"":999," &
             """reset_after"":14400000,""max_concurrency"":1}}"),
          Headers => <>));
      declare
         Client : Discord.REST.Client;
      begin
         Discord.REST.Configure
           (Client,
            HTTP       => HTTP'Access,
            Token      => "test-token",
            User_Agent => "Discord_Ada/tests",
            Base_URL   => "https://example.invalid/api/v10");
         declare
            Result : constant Discord.Gateway.Discovery.Result :=
              Discord.Gateway.Discovery.Get_Gateway (Client);
         begin
            Assert (Result.Success, "Get Gateway Bot must decode");
            Assert
              (Result.Info.Recommended_Shards = 2
               and then Result.Info.Session_Start.Remaining = 999,
               "Gateway discovery metadata was decoded incorrectly");
         end;
      end;

      Ready_WS.Enqueue
        (Text_Event
           ("{""op"":10,""d"":{""heartbeat_interval"":1000}}"));
      Ready_WS.Enqueue
        (Text_Event
           ("{""op"":0,""s"":42,""t"":""READY""," &
            """d"":{""session_id"":""session-1""," &
            """resume_gateway_url"":""wss://resume.discord.gg""}}"));

      declare
         Session : Discord.Gateway.Session.Object;
         Ready   : Boolean;
         Options : constant Discord.Gateway.Session.Session_Options :=
           (Poll_Interval            => 0.002,
            Reconnect_Min            => 0.002,
            Reconnect_Max            => 0.01,
            Invalid_Session_Min      => 0.002,
            Invalid_Session_Max      => 0.002,
            Initial_Heartbeat_Jitter => False);
      begin
         Discord.Gateway.Session.Configure
           (Session,
            Socket      => Ready_WS'Access,
            Token       => "test-token",
            Intents     => Discord.Gateway.Intents.Guilds,
            Gateway_URL => "wss://gateway.discord.gg",
            Options     => Options);
         Discord.Gateway.Session.Start (Session);
         Discord.Gateway.Session.Wait_Until_Ready
           (Session, 1.0, Ready);
         Assert (Ready, "Gateway session must reach Ready");
         Assert
           (Discord.Gateway.Session.Session_Id (Session) = "session-1"
            and then Discord.Gateway.Session.Sequence (Session) = 42,
            "READY must save session ID and sequence");
         Assert
           (Count_Opcode (Ready_WS, Discord.Gateway.Opcodes.Identify) = 1,
            "first Hello must send Identify");

         Ready_WS.Enqueue
           ((Kind       => Discord.Transport.WebSocket.Closed,
             Data       => Null_Unbounded_String,
             Close_Code => 1_001));
         Ready_WS.Enqueue
           (Text_Event
              ("{""op"":10,""d"":{""heartbeat_interval"":1000}}"));
         Ready_WS.Enqueue
           (Text_Event
              ("{""op"":0,""s"":43,""t"":""RESUMED"",""d"":{}}"));

         for Attempt in 1 .. 100 loop
            exit when Count_Opcode
              (Ready_WS, Discord.Gateway.Opcodes.Resume) > 0
              and then Discord.Gateway.Session.Sequence (Session) = 43;
            delay 0.002;
         end loop;
         Assert
           (Count_Opcode (Ready_WS, Discord.Gateway.Opcodes.Resume) = 1,
            "reconnect after READY must send Resume");
         Assert
           (Discord.Gateway.Session.State (Session)
              = Discord.Gateway.Session.Ready
            and then Discord.Gateway.Session.Sequence (Session) = 43,
            "RESUMED must restore Ready and update sequence");

         Discord.Gateway.Session.Stop (Session);
         Assert
           (Discord.Gateway.Session.State (Session)
              = Discord.Gateway.Session.Stopped,
            "Stop must terminate the Gateway worker");
      end;

      ACK_WS.Enqueue
        (Text_Event
           ("{""op"":10,""d"":{""heartbeat_interval"":10}}"));
      declare
         Session : Discord.Gateway.Session.Object;
         Options : constant Discord.Gateway.Session.Session_Options :=
           (Poll_Interval            => 0.002,
            Reconnect_Min            => 0.002,
            Reconnect_Max            => 0.01,
            Invalid_Session_Min      => 0.002,
            Invalid_Session_Max      => 0.002,
            Initial_Heartbeat_Jitter => False);
      begin
         Discord.Gateway.Session.Configure
           (Session,
            Socket  => ACK_WS'Access,
            Token   => "test-token",
            Intents => Discord.Gateway.Intents.Guilds,
            Options => Options);
         Discord.Gateway.Session.Start (Session);
         for Attempt in 1 .. 100 loop
            exit when Discord.Gateway.Session.Reconnect_Count (Session) > 0;
            delay 0.002;
         end loop;
         Assert
           (Discord.Gateway.Session.Reconnect_Count (Session) > 0,
            "missing heartbeat ACK must trigger reconnect");
         Assert
           (Ada.Strings.Fixed.Index
              (Discord.Gateway.Session.Last_Error (Session), "ACK") > 0,
            "missing heartbeat ACK must be reported");
         Discord.Gateway.Session.Stop (Session);
      end;
   end Run_Test;
end Discord_Ada_Gateway_Test;
