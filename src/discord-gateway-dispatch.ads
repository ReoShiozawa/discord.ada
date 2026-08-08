with Ada.Finalization;
with Ada.Strings.Unbounded;
with Discord.Cache;
with Discord.Gateway.Event_Sinks;
with Discord.JSON;
with Discord.Models.Channels;
with Discord.Models.Guilds;
with Discord.Models.Interactions;
with Discord.Models.Messages;

package Discord.Gateway.Dispatch is
   Maximum_Workers : constant := 8;

   type Ready_Info is record
      Session_Id         : Ada.Strings.Unbounded.Unbounded_String;
      Resume_Gateway_URL : Ada.Strings.Unbounded.Unbounded_String;
      Raw_Data           : Discord.JSON.Value := Discord.JSON.Null_Value;
   end record;

   type Message_Handler is access procedure
     (Event_Name : String;
      Item       : Discord.Models.Messages.Message);
   type Guild_Handler is access procedure
     (Event_Name : String;
      Item       : Discord.Models.Guilds.Guild);
   type Channel_Handler is access procedure
     (Event_Name : String;
      Item       : Discord.Models.Channels.Channel);
   type Interaction_Handler is access procedure
     (Item : Discord.Models.Interactions.Interaction);
   type Ready_Handler is access procedure (Item : Ready_Info);
   type Resumed_Handler is access procedure;
   type Raw_Handler is access procedure
     (Event_Name   : String;
      Data         : Discord.JSON.Value;
      Has_Sequence : Boolean;
      Sequence     : Long_Long_Integer);
   type Error_Handler is access procedure
     (Event_Name : String;
      Message    : String);

   type Object is limited
     new Ada.Finalization.Limited_Controlled
       and Discord.Gateway.Event_Sinks.Sink
     with private;

   procedure Configure
     (This         : in out Object;
      Worker_Count : Positive := 2;
      Cache_Options : Discord.Cache.Options := (others => <>));
   procedure Start (This : in out Object);
   procedure Stop (This : in out Object);

   procedure On_Message
     (This    : in out Object;
      Handler : Message_Handler);
   procedure On_Guild
     (This    : in out Object;
      Handler : Guild_Handler);
   procedure On_Channel
     (This    : in out Object;
      Handler : Channel_Handler);
   procedure On_Interaction
     (This    : in out Object;
      Handler : Interaction_Handler);
   procedure On_Ready
     (This    : in out Object;
      Handler : Ready_Handler);
   procedure On_Resumed
     (This    : in out Object;
      Handler : Resumed_Handler);
   procedure On_Raw
     (This    : in out Object;
      Handler : Raw_Handler);
   procedure On_Error
     (This    : in out Object;
      Handler : Error_Handler);

   overriding procedure Submit
     (This : in out Object;
      Item : Discord.Gateway.Event_Sinks.Event);

   procedure Wait_Until_Idle
     (This    : in out Object;
      Timeout : Duration;
      Idle    : out Boolean);

   function Processed_Count (This : Object) return Natural;
   function Dropped_Count (This : Object) return Natural;
   function Handler_Error_Count (This : Object) return Natural;

   type Cache_Access is access all Discord.Cache.Object;
   function Resource_Cache (This : aliased in out Object) return Cache_Access;

private
   Queue_Capacity : constant := 256;

   type Work_Item is record
      Shutdown : Boolean := False;
      Event    : Discord.Gateway.Event_Sinks.Event;
   end record;
   type Work_Array is
     array (Positive range 1 .. Queue_Capacity) of Work_Item;

   protected type Work_Queue is
      procedure Reset;
      procedure Try_Submit
        (Item     : Discord.Gateway.Event_Sinks.Event;
         Accepted : out Boolean);
      procedure Note_Dropped;
      entry Submit_Shutdown;
      entry Dequeue (Item : out Work_Item);
      procedure Complete;
      procedure Note_Handler_Error;
      entry Wait_Idle;
      function Processed_Count return Natural;
      function Dropped_Count return Natural;
      function Handler_Error_Count return Natural;
   private
      Items          : Work_Array;
      Head           : Positive := 1;
      Tail           : Positive := 1;
      Count          : Natural range 0 .. Queue_Capacity := 0;
      Active         : Natural := 0;
      Processed      : Natural := 0;
      Dropped        : Natural := 0;
      Handler_Errors : Natural := 0;
   end Work_Queue;

   protected type Handler_Registry is
      procedure Set_Message (Handler : Message_Handler);
      procedure Set_Guild (Handler : Guild_Handler);
      procedure Set_Channel (Handler : Channel_Handler);
      procedure Set_Interaction (Handler : Interaction_Handler);
      procedure Set_Ready (Handler : Ready_Handler);
      procedure Set_Resumed (Handler : Resumed_Handler);
      procedure Set_Raw (Handler : Raw_Handler);
      procedure Set_Error (Handler : Error_Handler);
      function Message return Message_Handler;
      function Guild return Guild_Handler;
      function Channel return Channel_Handler;
      function Interaction return Interaction_Handler;
      function Ready return Ready_Handler;
      function Resumed return Resumed_Handler;
      function Raw return Raw_Handler;
      function Error return Error_Handler;
   private
      Message_Value     : Message_Handler;
      Guild_Value       : Guild_Handler;
      Channel_Value     : Channel_Handler;
      Interaction_Value : Interaction_Handler;
      Ready_Value       : Ready_Handler;
      Resumed_Value     : Resumed_Handler;
      Raw_Value         : Raw_Handler;
      Error_Value       : Error_Handler;
   end Handler_Registry;

   task type Worker_Task
     (Queue    : not null access Work_Queue;
      Handlers : not null access Handler_Registry;
      Cache    : not null access Discord.Cache.Object);
   type Worker_Access is access Worker_Task;
   type Worker_Array is
     array (Positive range 1 .. Maximum_Workers) of Worker_Access;

   type Object is limited
     new Ada.Finalization.Limited_Controlled
       and Discord.Gateway.Event_Sinks.Sink
   with record
      Queue        : aliased Work_Queue;
      Handlers     : aliased Handler_Registry;
      Cache        : aliased Discord.Cache.Object;
      Workers      : Worker_Array := [others => null];
      Worker_Count : Positive := 2;
      Started      : Boolean := False;
   end record;

   overriding procedure Finalize (This : in out Object);
end Discord.Gateway.Dispatch;
