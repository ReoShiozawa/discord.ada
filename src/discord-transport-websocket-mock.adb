with Discord.Errors;

package body Discord.Transport.WebSocket.Mock is
   protected body State is
      procedure Connect (URI : String) is
      begin
         State.URI := Ada.Strings.Unbounded.To_Unbounded_String (URI);
         Open_State := True;
         while not Incoming.Is_Empty
           and then Incoming.First_Element.Kind in
             Discord.Transport.WebSocket.Closed
               | Discord.Transport.WebSocket.Failed
         loop
            Incoming.Delete_First;
         end loop;
      end Connect;

      procedure Send_Text (Message : String) is
      begin
         if not Open_State then
            raise Discord.Errors.WebSocket_Error with
              "mock WebSocket is not connected";
         elsif Message'Length
           > Discord.Transport.WebSocket.Maximum_Gateway_Payload_Size
         then
            raise Discord.Errors.WebSocket_Error with
              "WebSocket payload exceeds 4096 bytes";
         end if;
         Outgoing.Append
           (Ada.Strings.Unbounded.To_Unbounded_String (Message));
      end Send_Text;

      procedure Dequeue
        (Item      : out Discord.Transport.WebSocket.Event;
         Available : out Boolean)
      is
      begin
         if Incoming.Is_Empty then
            Item := (others => <>);
            Available := False;
            return;
         end if;

         Item := Incoming.First_Element;
         Incoming.Delete_First;
         Available := True;
         if Item.Kind in Discord.Transport.WebSocket.Closed
           | Discord.Transport.WebSocket.Failed
         then
            Open_State := False;
         end if;
      end Dequeue;

      procedure Close (Code : Natural; Reason : String) is
      begin
         Open_State := False;
         Incoming.Append
           (Discord.Transport.WebSocket.Event'
              (Kind       => Discord.Transport.WebSocket.Closed,
               Data       =>
                 Ada.Strings.Unbounded.To_Unbounded_String (Reason),
               Close_Code => Code));
      end Close;

      procedure Enqueue (Item : Discord.Transport.WebSocket.Event) is
      begin
         Incoming.Append (Item);
      end Enqueue;

      function Is_Open return Boolean is (Open_State);
      function Sent_Count return Natural is (Natural (Outgoing.Length));
      function Sent_Message (Index : Positive)
         return Ada.Strings.Unbounded.Unbounded_String is
        (Outgoing.Element (Index));
      function Connected_URI return Ada.Strings.Unbounded.Unbounded_String is
        (URI);
   end State;

   overriding procedure Connect
     (This : in out Transport;
      URI  : String)
   is
   begin
      This.Data.Connect (URI);
   end Connect;

   overriding procedure Send_Text
     (This    : in out Transport;
      Message : String)
   is
   begin
      This.Data.Send_Text (Message);
   end Send_Text;

   overriding procedure Poll
     (This      : in out Transport;
      Item      : out Discord.Transport.WebSocket.Event;
      Available : out Boolean;
      Timeout   : Duration)
   is
   begin
      This.Data.Dequeue (Item, Available);
      if not Available and then Timeout > 0.0 then
         delay Timeout;
         This.Data.Dequeue (Item, Available);
      end if;
   end Poll;

   overriding procedure Close
     (This   : in out Transport;
      Code   : Natural := 1_000;
      Reason : String := "")
   is
   begin
      This.Data.Close (Code, Reason);
   end Close;

   overriding function Is_Open (This : Transport) return Boolean is
     (This.Data.Is_Open);

   procedure Enqueue
     (This : in out Transport;
      Item : Discord.Transport.WebSocket.Event)
   is
   begin
      This.Data.Enqueue (Item);
   end Enqueue;

   function Sent_Count (This : Transport) return Natural is
     (This.Data.Sent_Count);

   function Sent_Message
     (This  : Transport;
      Index : Positive)
      return String
   is
     (Ada.Strings.Unbounded.To_String (This.Data.Sent_Message (Index)));

   function Connected_URI (This : Transport) return String is
     (Ada.Strings.Unbounded.To_String (This.Data.Connected_URI));
end Discord.Transport.WebSocket.Mock;
