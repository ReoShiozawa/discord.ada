with Ada.Strings.Unbounded;
with AUnit.Assertions;
with Discord.Cache;
with Discord.Client;
with Discord.Gateway.Dispatch;
with Discord.Gateway.Intents;
with Discord.Gateway.Session;
with Discord.JSON;
with Discord.Models.Channels;
with Discord.Models.Guilds;
with Discord.Models.Interactions;
with Discord.Models.Messages;
with Discord.Models.Users;
with Discord.REST;
with Discord.Transport.HTTP.Mock;
with Discord.Transport.WebSocket;
with Discord.Transport.WebSocket.Mock;
with Discord.Types.Snowflakes;

package body Discord_Ada_Client_Test is
   HTTP : aliased Discord.Transport.HTTP.Mock.Transport;
   WS   : aliased Discord.Transport.WebSocket.Mock.Transport;

   protected Observed is
      procedure Reset;
      procedure Note_Message
        (Id : Discord.Types.Snowflakes.Snowflake);
      procedure Note_Guild;
      procedure Note_Channel;
      procedure Note_Interaction;
      procedure Note_Ready;
      procedure Note_Raw (Name : String);
      procedure Note_Error;
      function Message_Count return Natural;
      function Guild_Count return Natural;
      function Channel_Count return Natural;
      function Interaction_Count return Natural;
      function Ready_Count return Natural;
      function Raw_Count return Natural;
      function Error_Count return Natural;
      function Unknown_Seen return Boolean;
      function Message_Id return Discord.Types.Snowflakes.Snowflake;
   private
      Messages     : Natural := 0;
      Guilds       : Natural := 0;
      Channels     : Natural := 0;
      Interactions : Natural := 0;
      Readies      : Natural := 0;
      Raws         : Natural := 0;
      Errors       : Natural := 0;
      Unknown      : Boolean := False;
      Last_Message : Discord.Types.Snowflakes.Snowflake := 0;
   end Observed;

   protected body Observed is
      procedure Reset is
      begin
         Messages := 0;
         Guilds := 0;
         Channels := 0;
         Interactions := 0;
         Readies := 0;
         Raws := 0;
         Errors := 0;
         Unknown := False;
         Last_Message := 0;
      end Reset;

      procedure Note_Message
        (Id : Discord.Types.Snowflakes.Snowflake)
      is
      begin
         Messages := Messages + 1;
         Last_Message := Id;
      end Note_Message;

      procedure Note_Guild is
      begin
         Guilds := Guilds + 1;
      end Note_Guild;

      procedure Note_Channel is
      begin
         Channels := Channels + 1;
      end Note_Channel;

      procedure Note_Interaction is
      begin
         Interactions := Interactions + 1;
      end Note_Interaction;

      procedure Note_Ready is
      begin
         Readies := Readies + 1;
      end Note_Ready;

      procedure Note_Raw (Name : String) is
      begin
         Raws := Raws + 1;
         if Name = "FUTURE_EVENT" then
            Unknown := True;
         end if;
      end Note_Raw;

      procedure Note_Error is
      begin
         Errors := Errors + 1;
      end Note_Error;

      function Message_Count return Natural is (Messages);
      function Guild_Count return Natural is (Guilds);
      function Channel_Count return Natural is (Channels);
      function Interaction_Count return Natural is (Interactions);
      function Ready_Count return Natural is (Readies);
      function Raw_Count return Natural is (Raws);
      function Error_Count return Natural is (Errors);
      function Unknown_Seen return Boolean is (Unknown);
      function Message_Id return Discord.Types.Snowflakes.Snowflake is
        (Last_Message);
   end Observed;

   procedure Handle_Message
     (Event_Name : String;
      Item       : Discord.Models.Messages.Message)
   is
      pragma Unreferenced (Event_Name);
   begin
      Observed.Note_Message (Item.Id);
      raise Program_Error with "intentional handler failure";
   end Handle_Message;

   procedure Handle_Guild
     (Event_Name : String;
      Item       : Discord.Models.Guilds.Guild)
   is
      pragma Unreferenced (Event_Name, Item);
   begin
      Observed.Note_Guild;
   end Handle_Guild;

   procedure Handle_Channel
     (Event_Name : String;
      Item       : Discord.Models.Channels.Channel)
   is
      pragma Unreferenced (Event_Name, Item);
   begin
      Observed.Note_Channel;
   end Handle_Channel;

   procedure Handle_Interaction
     (Item : Discord.Models.Interactions.Interaction)
   is
      pragma Unreferenced (Item);
   begin
      Observed.Note_Interaction;
   end Handle_Interaction;

   procedure Handle_Ready (Item : Discord.Gateway.Dispatch.Ready_Info) is
      pragma Unreferenced (Item);
   begin
      Observed.Note_Ready;
   end Handle_Ready;

   procedure Handle_Raw
     (Event_Name   : String;
      Data         : Discord.JSON.Value;
      Has_Sequence : Boolean;
      Sequence     : Long_Long_Integer)
   is
      pragma Unreferenced (Data, Has_Sequence, Sequence);
   begin
      Observed.Note_Raw (Event_Name);
   end Handle_Raw;

   procedure Handle_Error (Event_Name : String; Message : String) is
      pragma Unreferenced (Event_Name, Message);
   begin
      Observed.Note_Error;
   end Handle_Error;

   function Event (Document : String)
      return Discord.Transport.WebSocket.Event
   is
     ((Kind       => Discord.Transport.WebSocket.Text_Message,
       Data       => Ada.Strings.Unbounded.To_Unbounded_String (Document),
       Close_Code => 0));

   User_JSON : constant String :=
     "{""id"":""80351110224678912""," &
     """username"":""Nelly"",""discriminator"":""0""," &
     """global_name"":null,""avatar"":null}";
   Message_JSON : constant String :=
     "{""id"":""1000"",""channel_id"":""123""," &
     """author"":" & User_JSON & ",""content"":""hello""," &
     """timestamp"":""2026-07-18T00:00:00Z""," &
     """edited_timestamp"":null,""tts"":false," &
     """mention_everyone"":false,""pinned"":false,""type"":0}";

   overriding function Name (T : Test) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Discord_Ada Phase 8 dispatch and Client API");
   end Name;

   overriding procedure Run_Test (T : in out Test) is
      pragma Unreferenced (T);
      use AUnit.Assertions;
      use type Discord.Types.Snowflakes.Snowflake;
      use type Discord.Gateway.Intents.Intent_Set;
      Bot   : aliased Discord.Client.Client;
      Ready : Boolean;
   begin
      Observed.Reset;

      WS.Enqueue
        (Event ("{""op"":10,""d"":{""heartbeat_interval"":1000}}"));
      WS.Enqueue
        (Event
           ("{""op"":0,""s"":1,""t"":""READY""," &
            """d"":{""session_id"":""phase-8""," &
            """resume_gateway_url"":""wss://resume.discord.gg""}}"));
      WS.Enqueue
        (Event
           ("{""op"":0,""s"":2,""t"":""MESSAGE_CREATE"",""d"":" &
            Message_JSON & "}"));
      WS.Enqueue
        (Event
           ("{""op"":0,""s"":3,""t"":""INTERACTION_CREATE""," &
            """d"":{""id"":""2000"",""application_id"":""3000""," &
            """type"":2,""token"":""interaction-token""," &
            """channel_id"":""123"",""data"":{""name"":""ping""}}}"));
      WS.Enqueue
        (Event
           ("{""op"":0,""s"":4,""t"":""GUILD_CREATE""," &
            """d"":{""id"":""4000"",""name"":""Test Guild""}}"));
      WS.Enqueue
        (Event
           ("{""op"":0,""s"":5,""t"":""CHANNEL_CREATE""," &
            """d"":{""id"":""123"",""type"":0,""name"":""general""}}"));
      WS.Enqueue
        (Event
           ("{""op"":0,""s"":6,""t"":""FUTURE_EVENT""," &
            """d"":{""future"":true}}"));

      Discord.Client.Configure
        (Bot,
         HTTP =>
           Discord.REST.Transport_Access'(HTTP'Access),
         Socket =>
           Discord.Gateway.Session.WebSocket_Access'(WS'Access),
         Token        => "test-token",
         Intents      =>
           Discord.Gateway.Intents.Guilds
           or Discord.Gateway.Intents.Guild_Messages,
         User_Agent   => "Discord_Ada/tests",
         Base_URL     => "https://example.invalid/api/v10",
         Worker_Count => 2);
      Discord.Client.On_Message (Bot, Handle_Message'Access);
      Discord.Client.On_Guild (Bot, Handle_Guild'Access);
      Discord.Client.On_Channel (Bot, Handle_Channel'Access);
      Discord.Client.On_Interaction (Bot, Handle_Interaction'Access);
      Discord.Client.On_Ready (Bot, Handle_Ready'Access);
      Discord.Client.On_Raw (Bot, Handle_Raw'Access);
      Discord.Client.On_Error (Bot, Handle_Error'Access);

      Discord.Client.Start (Bot);
      Discord.Client.Wait_Until_Ready (Bot, 1.0, Ready);
      Assert (Ready, "high-level Client must reach Ready");

      for Attempt in 1 .. 200 loop
         exit when Observed.Raw_Count >= 6;
         delay 0.002;
      end loop;

      Assert
        (Observed.Message_Count = 1
         and then Observed.Message_Id = 1_000,
         "Message Create must be decoded into a typed Message");
      Assert
        (Observed.Interaction_Count = 1,
         "Interaction Create must reach its typed handler");
      Assert
        (Observed.Guild_Count = 1 and then Observed.Channel_Count = 1,
         "Guild and Channel events must reach typed handlers");
      Assert
        (Observed.Ready_Count = 1,
         "READY must reach the lifecycle handler");
      Assert
        (Observed.Unknown_Seen,
         "unknown events must reach the Raw handler");
      Assert
        (Observed.Error_Count = 1 and then Observed.Raw_Count = 6,
         "handler failure must be isolated without stopping dispatch");

      declare
         Cache : constant Discord.Client.Cache_Access :=
           Discord.Client.Resource_Cache (Bot);
         Snapshot : constant Discord.Client.Metrics_Snapshot :=
           Discord.Client.Metrics (Bot);
         Found : Boolean;
         User  : Discord.Models.Users.User;
         Guild : Discord.Models.Guilds.Guild;
         Channel : Discord.Models.Channels.Channel;
      begin
         Discord.Cache.Find (Cache.all, 80_351_110_224_678_912, Found, User);
         Assert
           (Found,
            "Message Create authors must be placed in the resource cache");
         Discord.Cache.Find (Cache.all, 4_000, Found, Guild);
         Assert (Found, "Guild Create must be placed in the resource cache");
         Discord.Cache.Find (Cache.all, 123, Found, Channel);
         Assert (Found, "Channel Create must be placed in the resource cache");
         Assert
           (Snapshot.Dispatch_Processed >= 6
            and then Snapshot.Handler_Errors = 1
            and then Snapshot.Cached_Users = 1
            and then Snapshot.Cached_Guilds = 1
            and then Snapshot.Cached_Channels = 1,
            "Client metrics must combine dispatch and resource cache counters");
      end;

      Discord.Client.Stop (Bot);
   end Run_Test;
end Discord_Ada_Client_Test;
