with Ada.Environment_Variables;
with Discord.Cache;
with Discord.Errors;
with Discord.Gateway.Event_Sinks;

package body Discord.Client is
   use type Discord.Gateway.Session.Session_State;

   procedure Configure_Common
     (Bot          : in out Client;
      HTTP         : not null Discord.REST.Transport_Access;
      Socket       : not null Discord.Gateway.Session.WebSocket_Access;
      Token        : String;
      Intents      : Discord.Gateway.Intents.Intent_Set;
      User_Agent   : String;
      Base_URL     : String;
      Gateway_URL  : String;
      OS           : String;
      Worker_Count : Positive)
   is
   begin
      if Bot.Running then
         Stop (Bot);
      end if;

      Discord.REST.Configure
        (Bot.REST_Client,
         HTTP       => HTTP,
         Token      => Token,
         User_Agent => User_Agent,
         Base_URL   => Base_URL);
      Discord.Gateway.Dispatch.Configure
        (Bot.Dispatcher, Worker_Count);
      Discord.Gateway.Session.Configure
        (Bot.Gateway,
         Socket      => Socket,
         Token       => Token,
         Intents     => Intents,
         Gateway_URL => Gateway_URL,
         OS          => OS,
         Event_Sink  =>
           Discord.Gateway.Event_Sinks.Sink_Access'
             (Bot.Dispatcher'Unchecked_Access));
      Bot.Configured := True;
   end Configure_Common;

   procedure Configure
     (Bot          : in out Client;
      Token        : String;
      Intents      : Discord.Gateway.Intents.Intent_Set;
      User_Agent   : String;
      Gateway_URL  : String := "wss://gateway.discord.gg";
      OS           : String := "unknown";
      Worker_Count : Positive := 2)
   is
   begin
      Configure_Common
        (Bot,
         HTTP =>
           Discord.REST.Transport_Access'
             (Bot.Owned_HTTP'Unchecked_Access),
         Socket =>
           Discord.Gateway.Session.WebSocket_Access'
             (Bot.Owned_Socket'Unchecked_Access),
         Token        => Token,
         Intents      => Intents,
         User_Agent   => User_Agent,
         Base_URL     => Discord.REST.Default_API_Base_URL,
         Gateway_URL  => Gateway_URL,
         OS           => OS,
         Worker_Count => Worker_Count);
   end Configure;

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
      Worker_Count : Positive := 2)
   is
   begin
      Configure_Common
        (Bot,
         HTTP,
         Socket,
         Token,
         Intents,
         User_Agent,
         Base_URL,
         Gateway_URL,
         OS,
         Worker_Count);
   end Configure;

   procedure On_Message
     (Bot     : in out Client;
      Handler : Discord.Gateway.Dispatch.Message_Handler)
   is
   begin
      Discord.Gateway.Dispatch.On_Message (Bot.Dispatcher, Handler);
   end On_Message;

   procedure On_Guild
     (Bot     : in out Client;
      Handler : Discord.Gateway.Dispatch.Guild_Handler)
   is
   begin
      Discord.Gateway.Dispatch.On_Guild (Bot.Dispatcher, Handler);
   end On_Guild;

   procedure On_Channel
     (Bot     : in out Client;
      Handler : Discord.Gateway.Dispatch.Channel_Handler)
   is
   begin
      Discord.Gateway.Dispatch.On_Channel (Bot.Dispatcher, Handler);
   end On_Channel;

   procedure On_Interaction
     (Bot     : in out Client;
      Handler : Discord.Gateway.Dispatch.Interaction_Handler)
   is
   begin
      Discord.Gateway.Dispatch.On_Interaction
        (Bot.Dispatcher, Handler);
   end On_Interaction;

   procedure On_Ready
     (Bot     : in out Client;
      Handler : Discord.Gateway.Dispatch.Ready_Handler)
   is
   begin
      Discord.Gateway.Dispatch.On_Ready (Bot.Dispatcher, Handler);
   end On_Ready;

   procedure On_Resumed
     (Bot     : in out Client;
      Handler : Discord.Gateway.Dispatch.Resumed_Handler)
   is
   begin
      Discord.Gateway.Dispatch.On_Resumed (Bot.Dispatcher, Handler);
   end On_Resumed;

   procedure On_Raw
     (Bot     : in out Client;
      Handler : Discord.Gateway.Dispatch.Raw_Handler)
   is
   begin
      Discord.Gateway.Dispatch.On_Raw (Bot.Dispatcher, Handler);
   end On_Raw;

   procedure On_Error
     (Bot     : in out Client;
      Handler : Discord.Gateway.Dispatch.Error_Handler)
   is
   begin
      Discord.Gateway.Dispatch.On_Error (Bot.Dispatcher, Handler);
   end On_Error;

   procedure Start (Bot : in out Client) is
   begin
      if not Bot.Configured then
         raise Discord.Errors.Configuration_Error with
           "Discord client is not configured";
      elsif Bot.Running then
         return;
      end if;

      Discord.Gateway.Dispatch.Start (Bot.Dispatcher);
      begin
         Discord.Gateway.Session.Start (Bot.Gateway);
         Bot.Running := True;
      exception
         when others =>
            Discord.Gateway.Dispatch.Stop (Bot.Dispatcher);
            raise;
      end;
   end Start;

   procedure Run
     (Bot           : in out Client;
      Ready_Timeout : Duration := 30.0)
   is
      Ready : Boolean;
   begin
      Start (Bot);
      Wait_Until_Ready (Bot, Ready_Timeout, Ready);
      if not Ready then
         declare
            Message : constant String := Last_Error (Bot);
         begin
            Stop (Bot);
            raise Discord.Errors.Gateway_Error with
              (if Message'Length > 0
               then Message
               else "Gateway did not reach Ready before the timeout");
         end;
      end if;

      loop
         exit when State (Bot) = Discord.Gateway.Session.Stopped;
         if State (Bot) = Discord.Gateway.Session.Failed then
            declare
               Message : constant String := Last_Error (Bot);
            begin
               Stop (Bot);
               raise Discord.Errors.Gateway_Error with Message;
            end;
         end if;
         delay 0.1;
      end loop;
   end Run;

   procedure Stop (Bot : in out Client) is
   begin
      Discord.Gateway.Session.Stop (Bot.Gateway);
      Discord.Gateway.Dispatch.Stop (Bot.Dispatcher);
      Bot.Running := False;
   end Stop;

   procedure Wait_Until_Ready
     (Bot       : in out Client;
      Timeout   : Duration;
      Succeeded : out Boolean)
   is
   begin
      Discord.Gateway.Session.Wait_Until_Ready
        (Bot.Gateway, Timeout, Succeeded);
   end Wait_Until_Ready;

   function State
     (Bot : Client)
      return Discord.Gateway.Session.Session_State
   is
     (Discord.Gateway.Session.State (Bot.Gateway));

   function Last_Error (Bot : Client) return String is
     (Discord.Gateway.Session.Last_Error (Bot.Gateway));

   function REST_API
     (Bot : aliased in out Client)
      return REST_Client_Access
   is
     (REST_Client_Access'(Bot.REST_Client'Unchecked_Access));

   function Resource_Cache
     (Bot : aliased in out Client)
      return Cache_Access
   is
     (Discord.Gateway.Dispatch.Resource_Cache (Bot.Dispatcher));

   function Metrics (Bot : in out Client) return Metrics_Snapshot is
      Cache : constant Discord.Gateway.Dispatch.Cache_Access :=
        Discord.Gateway.Dispatch.Resource_Cache (Bot.Dispatcher);
   begin
      return
        (Gateway_State      => Discord.Gateway.Session.State (Bot.Gateway),
         Gateway_Reconnects =>
           Discord.Gateway.Session.Reconnect_Count (Bot.Gateway),
         Dispatch_Processed =>
           Discord.Gateway.Dispatch.Processed_Count (Bot.Dispatcher),
         Dispatch_Dropped   =>
           Discord.Gateway.Dispatch.Dropped_Count (Bot.Dispatcher),
         Handler_Errors     =>
           Discord.Gateway.Dispatch.Handler_Error_Count (Bot.Dispatcher),
         Cached_Users       => Discord.Cache.User_Count (Cache.all),
         Cached_Guilds      => Discord.Cache.Guild_Count (Cache.all),
         Cached_Channels    => Discord.Cache.Channel_Count (Cache.all));
   end Metrics;

   function Token_From_Environment
     (Variable : String := "DISCORD_BOT_TOKEN")
      return String
   is
   begin
      if not Ada.Environment_Variables.Exists (Variable) then
         raise Discord.Errors.Configuration_Error with
           "environment variable " & Variable & " is not set";
      end if;
      return Ada.Environment_Variables.Value (Variable);
   end Token_From_Environment;

   overriding procedure Finalize (Bot : in out Client) is
   begin
      Stop (Bot);
   exception
      when others =>
         null;
   end Finalize;
end Discord.Client;
