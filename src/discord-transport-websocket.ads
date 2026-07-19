with Ada.Strings.Unbounded;

package Discord.Transport.WebSocket is
   Maximum_Gateway_Payload_Size : constant := 4_096;

   type Event_Kind is
     (Opened,
      Text_Message,
      Closed,
      Failed);

   type Event is record
      Kind       : Event_Kind := Opened;
      Data       : Ada.Strings.Unbounded.Unbounded_String;
      Close_Code : Natural := 0;
   end record;

   type Transport is limited interface;

   procedure Connect
     (This : in out Transport;
      URI  : String)
      is abstract;

   procedure Send_Text
     (This    : in out Transport;
      Message : String)
      is abstract;

   procedure Poll
     (This      : in out Transport;
      Item      : out Event;
      Available : out Boolean;
      Timeout   : Duration)
      is abstract;

   procedure Close
     (This   : in out Transport;
      Code   : Natural := 1_000;
      Reason : String := "")
      is abstract;

   function Is_Open (This : Transport) return Boolean is abstract;
end Discord.Transport.WebSocket;
