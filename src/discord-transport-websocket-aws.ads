with Ada.Finalization;
with Ada.Strings.Unbounded;
private with AWS.Net.WebSocket;

package Discord.Transport.WebSocket.AWS is
   Default_Gateway_URI : constant String :=
     "wss://gateway.discord.gg/?v=10&encoding=json";

   type Transport is
     new Ada.Finalization.Limited_Controlled
       and Discord.Transport.WebSocket.Transport
     with private;

   overriding procedure Connect
     (This : in out Transport;
      URI  : String);

   overriding procedure Send_Text
     (This    : in out Transport;
      Message : String);

   overriding procedure Poll
     (This      : in out Transport;
      Item      : out Discord.Transport.WebSocket.Event;
      Available : out Boolean;
      Timeout   : Duration);

   overriding procedure Close
     (This   : in out Transport;
      Code   : Natural := 1_000;
      Reason : String := "");

   overriding function Is_Open (This : Transport) return Boolean;

private
   Queue_Capacity : constant := 128;

   type Event_Array is
     array (Positive range 1 .. Queue_Capacity)
       of Discord.Transport.WebSocket.Event;

   protected type Event_Queue is
      procedure Try_Enqueue
        (Item     : Discord.Transport.WebSocket.Event;
         Accepted : out Boolean);
      entry Dequeue (Item : out Discord.Transport.WebSocket.Event);
   private
      Items : Event_Array;
      Head  : Positive := 1;
      Tail  : Positive := 1;
      Count : Natural range 0 .. Queue_Capacity := 0;
   end Event_Queue;

   type Event_Queue_Access is access all Event_Queue;

   type Message_Array is
     array (Positive range 1 .. Queue_Capacity)
       of Ada.Strings.Unbounded.Unbounded_String;

   protected type Message_Queue is
      procedure Try_Enqueue
        (Item     : Ada.Strings.Unbounded.Unbounded_String;
         Accepted : out Boolean);
      procedure Try_Dequeue
        (Item      : out Ada.Strings.Unbounded.Unbounded_String;
         Available : out Boolean);
   private
      Items : Message_Array;
      Head  : Positive := 1;
      Tail  : Positive := 1;
      Count : Natural range 0 .. Queue_Capacity := 0;
   end Message_Queue;

   type Message_Queue_Access is access all Message_Queue;

   protected type Connection_State is
      procedure Set_Open;
      procedure Set_Closed;
      procedure Request_Close (Code : Natural; Reason : String);
      procedure Close_Request
        (Requested : out Boolean;
         Code      : out Natural;
         Reason    : out Ada.Strings.Unbounded.Unbounded_String);
      function Is_Open return Boolean;
      entry Wait_Closed;
   private
      Open_Flag       : Boolean := False;
      Close_Requested : Boolean := False;
      Requested_Code  : Natural := 1_000;
      Requested_Reason : Ada.Strings.Unbounded.Unbounded_String;
   end Connection_State;

   type Connection_State_Access is access all Connection_State;

   type Client_Socket is new Standard.AWS.Net.WebSocket.Object with record
      Events : Event_Queue_Access;
      State  : Connection_State_Access;
   end record;

   type Client_Socket_Access is access all Client_Socket;

   overriding procedure On_Message
     (Socket  : in out Client_Socket;
      Message : Ada.Strings.Unbounded.Unbounded_String);

   overriding procedure On_Open
     (Socket  : in out Client_Socket;
      Message : String);

   overriding procedure On_Close
     (Socket  : in out Client_Socket;
      Message : String);

   overriding procedure On_Error
     (Socket  : in out Client_Socket;
      Message : String);

   task type Poller
     (Socket   : not null Client_Socket_Access;
      Events   : not null Event_Queue_Access;
      Outgoing : not null Message_Queue_Access;
      State    : not null Connection_State_Access);

   type Poller_Access is access Poller;

   type Transport is
     new Ada.Finalization.Limited_Controlled
       and Discord.Transport.WebSocket.Transport
   with record
      Socket   : Client_Socket_Access;
      Events   : Event_Queue_Access;
      Outgoing : Message_Queue_Access;
      State    : Connection_State_Access;
      Worker   : Poller_Access;
   end record;

   overriding procedure Finalize (This : in out Transport);
end Discord.Transport.WebSocket.AWS;
