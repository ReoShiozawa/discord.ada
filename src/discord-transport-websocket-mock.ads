with Ada.Containers.Vectors;
with Ada.Strings.Unbounded;

package Discord.Transport.WebSocket.Mock is
   type Transport is limited
     new Discord.Transport.WebSocket.Transport with private;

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

   procedure Enqueue
     (This : in out Transport;
      Item : Discord.Transport.WebSocket.Event);

   function Sent_Count (This : Transport) return Natural;
   function Sent_Message
     (This  : Transport;
      Index : Positive)
      return String;
   function Connected_URI (This : Transport) return String;

private
   use type Ada.Strings.Unbounded.Unbounded_String;

   package Event_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Discord.Transport.WebSocket.Event);

   package String_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Ada.Strings.Unbounded.Unbounded_String);

   protected type State is
      procedure Connect (URI : String);
      procedure Send_Text (Message : String);
      procedure Dequeue
        (Item      : out Discord.Transport.WebSocket.Event;
         Available : out Boolean);
      procedure Close (Code : Natural; Reason : String);
      procedure Enqueue (Item : Discord.Transport.WebSocket.Event);
      function Is_Open return Boolean;
      function Sent_Count return Natural;
      function Sent_Message (Index : Positive)
         return Ada.Strings.Unbounded.Unbounded_String;
      function Connected_URI return Ada.Strings.Unbounded.Unbounded_String;

   private
      Open_State : Boolean := False;
      URI        : Ada.Strings.Unbounded.Unbounded_String;
      Incoming   : Event_Vectors.Vector;
      Outgoing   : String_Vectors.Vector;
   end State;

   type Transport is limited
     new Discord.Transport.WebSocket.Transport with record
      Data : State;
   end record;
end Discord.Transport.WebSocket.Mock;
