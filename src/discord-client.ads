with Ada.Finalization;
with Discord.Gateway.Dispatch;
with Discord.Gateway.Intents;
with Discord.Gateway.Session;
with Discord.REST;
with Discord.Transport.HTTP.AWS;
with Discord.Transport.WebSocket.AWS;

package Discord.Client is
   type Client is new Ada.Finalization.Limited_Controlled with private;

   procedure Configure
     (Bot          : in out Client;
      Token        : String;
      Intents      : Discord.Gateway.Intents.Intent_Set;
      User_Agent   : String;
      Gateway_URL  : String := "wss://gateway.discord.gg";
      OS           : String := "unknown";
      Worker_Count : Positive := 2);

   procedure Configure
     (Bot          : in out Client;
      HTTP         : not null Discord.REST.Transport_Access;
      Socket       : not null Discord.Gateway.Session.WebSocket_Access;
      Token        : String;
      Intents      : Discord.Gateway.Intents.Intent_Set;
      User_Agent   : String;
      Base_URL     : String := Discord.REST.Default_API_Base_URL;
      Gateway_URL  : String := "wss://gateway.discord.gg";
      OS           : String := "unknown";
      Worker_Count : Positive := 2);

   procedure On_Message
     (Bot     : in out Client;
      Handler : Discord.Gateway.Dispatch.Message_Handler);
   procedure On_Guild
     (Bot     : in out Client;
      Handler : Discord.Gateway.Dispatch.Guild_Handler);
   procedure On_Channel
     (Bot     : in out Client;
      Handler : Discord.Gateway.Dispatch.Channel_Handler);
   procedure On_Interaction
     (Bot     : in out Client;
      Handler : Discord.Gateway.Dispatch.Interaction_Handler);
   procedure On_Ready
     (Bot     : in out Client;
      Handler : Discord.Gateway.Dispatch.Ready_Handler);
   procedure On_Resumed
     (Bot     : in out Client;
      Handler : Discord.Gateway.Dispatch.Resumed_Handler);
   procedure On_Raw
     (Bot     : in out Client;
      Handler : Discord.Gateway.Dispatch.Raw_Handler);
   procedure On_Error
     (Bot     : in out Client;
      Handler : Discord.Gateway.Dispatch.Error_Handler);

   procedure Start (Bot : in out Client);
   procedure Run
     (Bot           : in out Client;
      Ready_Timeout : Duration := 30.0);
   procedure Stop (Bot : in out Client);
   procedure Wait_Until_Ready
     (Bot       : in out Client;
      Timeout   : Duration;
      Succeeded : out Boolean);

   function State
     (Bot : Client)
      return Discord.Gateway.Session.Session_State;
   function Last_Error (Bot : Client) return String;

   type REST_Client_Access is access all Discord.REST.Client;
   function REST_API
     (Bot : aliased in out Client)
      return REST_Client_Access;

   subtype Cache_Access is Discord.Gateway.Dispatch.Cache_Access;
   function Resource_Cache
     (Bot : aliased in out Client)
      return Cache_Access;

   type Metrics_Snapshot is record
      Gateway_State       : Discord.Gateway.Session.Session_State :=
        Discord.Gateway.Session.Stopped;
      Gateway_Reconnects  : Natural := 0;
      Dispatch_Processed  : Natural := 0;
      Dispatch_Dropped    : Natural := 0;
      Handler_Errors      : Natural := 0;
      Cached_Users        : Natural := 0;
      Cached_Guilds       : Natural := 0;
      Cached_Channels     : Natural := 0;
   end record;

   function Metrics (Bot : in out Client) return Metrics_Snapshot;

   function Token_From_Environment
     (Variable : String := "DISCORD_BOT_TOKEN")
      return String;

private
   type Client is new Ada.Finalization.Limited_Controlled with record
      Owned_HTTP   : aliased Discord.Transport.HTTP.AWS.Transport;
      Owned_Socket : aliased Discord.Transport.WebSocket.AWS.Transport;
      REST_Client  : aliased Discord.REST.Client;
      Dispatcher   : aliased Discord.Gateway.Dispatch.Object;
      Gateway      : Discord.Gateway.Session.Object;
      Configured   : Boolean := False;
      Running      : Boolean := False;
   end record;

   overriding procedure Finalize (Bot : in out Client);
end Discord.Client;
