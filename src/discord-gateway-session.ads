with Ada.Finalization;
with Ada.Strings.Unbounded;
with Discord.Gateway.Event_Sinks;
with Discord.Gateway.Intents;
with Discord.Transport.WebSocket;

package Discord.Gateway.Session is
   type Session_State is
     (Stopped,
      Connecting,
      Awaiting_Hello,
      Identifying,
      Resuming,
      Ready,
      Reconnecting,
      Stopping,
      Failed);

   type Session_Options is record
      Poll_Interval             : Duration := 0.05;
      Reconnect_Min             : Duration := 1.0;
      Reconnect_Max             : Duration := 60.0;
      Invalid_Session_Min       : Duration := 1.0;
      Invalid_Session_Max       : Duration := 5.0;
      Initial_Heartbeat_Jitter  : Boolean := True;
   end record;

   type WebSocket_Access is
     access all Discord.Transport.WebSocket.Transport'Class;

   type Object is new Ada.Finalization.Limited_Controlled with private;

   procedure Configure
     (This        : in out Object;
      Socket      : not null WebSocket_Access;
      Token       : String;
      Intents     : Discord.Gateway.Intents.Intent_Set;
      Gateway_URL : String := "wss://gateway.discord.gg";
      OS          : String := "unknown";
      Options     : Session_Options := (others => <>);
      Event_Sink  : Discord.Gateway.Event_Sinks.Sink_Access := null);

   procedure Start (This : in out Object);
   procedure Stop (This : in out Object);

   procedure Wait_Until_Ready
     (This      : in out Object;
      Timeout   : Duration;
      Succeeded : out Boolean);

   function State (This : Object) return Session_State;
   function Is_Ready (This : Object) return Boolean;
   function Has_Sequence (This : Object) return Boolean;
   function Sequence (This : Object) return Long_Long_Integer;
   function Session_Id (This : Object) return String;
   function Resume_Gateway_URL (This : Object) return String;
   function Last_Error (This : Object) return String;
   function Reconnect_Count (This : Object) return Natural;

private
   type Session_Config is record
      Token       : Ada.Strings.Unbounded.Unbounded_String;
      Intents     : Discord.Gateway.Intents.Intent_Set :=
        Discord.Gateway.Intents.None;
      Gateway_URL : Ada.Strings.Unbounded.Unbounded_String;
      OS          : Ada.Strings.Unbounded.Unbounded_String;
      Options     : Session_Options;
      Event_Sink  : Discord.Gateway.Event_Sinks.Sink_Access;
   end record;

   protected type Session_Control is
      procedure Prepare;
      procedure Request_Stop;
      function Stop_Requested return Boolean;
      procedure Set_State (Value : Session_State);
      function State return Session_State;
      procedure Set_Error (Message : String);
      function Last_Error return Ada.Strings.Unbounded.Unbounded_String;
      procedure Set_Sequence (Value : Long_Long_Integer);
      function Has_Sequence return Boolean;
      function Sequence return Long_Long_Integer;
      procedure Set_Session (Id : String; Resume_URL : String);
      procedure Clear_Session;
      function Has_Resumable_Session return Boolean;
      function Session_Id return Ada.Strings.Unbounded.Unbounded_String;
      function Resume_URL return Ada.Strings.Unbounded.Unbounded_String;
      procedure Note_Reconnect;
      function Reconnect_Count return Natural;
      entry Wait_Ready (Succeeded : out Boolean);
      entry Wait_Stopped;

   private
      Current_State    : Session_State := Stopped;
      Stop_Flag        : Boolean := False;
      Error_Message    : Ada.Strings.Unbounded.Unbounded_String;
      Sequence_Present : Boolean := False;
      Last_Sequence    : Long_Long_Integer := 0;
      Current_Session  : Ada.Strings.Unbounded.Unbounded_String;
      Current_Resume   : Ada.Strings.Unbounded.Unbounded_String;
      Reconnects       : Natural := 0;
   end Session_Control;

   task type Session_Worker
     (Socket  : not null WebSocket_Access;
      Control : not null access Session_Control;
      Config  : not null access constant Session_Config);
   type Worker_Access is access Session_Worker;

   type Object is new Ada.Finalization.Limited_Controlled with record
      Socket     : WebSocket_Access;
      Config     : aliased Session_Config;
      Control    : aliased Session_Control;
      Worker     : Worker_Access;
      Configured : Boolean := False;
   end record;

   overriding procedure Finalize (This : in out Object);
end Discord.Gateway.Session;
