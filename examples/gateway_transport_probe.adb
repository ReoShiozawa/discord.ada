with Ada.Strings.Unbounded;
with Ada.Text_IO;
with Discord.JSON;
with Discord.Transport.WebSocket;
with Discord.Transport.WebSocket.AWS;

procedure Gateway_Transport_Probe is
   use type Discord.JSON.Value_Kind;
   use type Discord.Transport.WebSocket.Event_Kind;

   Socket    : Discord.Transport.WebSocket.AWS.Transport;
   Item      : Discord.Transport.WebSocket.Event;
   Available : Boolean;
begin
   Discord.Transport.WebSocket.AWS.Connect
     (Socket, Discord.Transport.WebSocket.AWS.Default_Gateway_URI);

   if not Discord.Transport.WebSocket.AWS.Is_Open (Socket) then
      raise Program_Error with
        "Discord Gateway WebSocket did not enter the open state";
   end if;

   loop
      Discord.Transport.WebSocket.AWS.Poll
        (Socket, Item, Available, Timeout => 10.0);

      if not Available then
         raise Program_Error with "timed out waiting for Discord Gateway";
      elsif Item.Kind = Discord.Transport.WebSocket.Opened then
         Ada.Text_IO.Put_Line ("Discord Gateway WebSocket opened");
      elsif Item.Kind = Discord.Transport.WebSocket.Text_Message then
         declare
            Payload : constant Discord.JSON.Value :=
              Discord.JSON.Parse
                (Ada.Strings.Unbounded.To_String (Item.Data));
         begin
            if Discord.JSON.Kind (Payload) = Discord.JSON.Object_Kind
              and then Discord.JSON.Has_Field (Payload, "op")
              and then Discord.JSON.As_Integer
                (Discord.JSON.Field (Payload, "op")) = 10
            then
               Ada.Text_IO.Put_Line ("Discord Gateway Hello received");
               exit;
            end if;
         end;
      elsif Item.Kind in Discord.Transport.WebSocket.Closed
        | Discord.Transport.WebSocket.Failed
      then
         raise Program_Error with
           "Discord Gateway closed before Hello: "
           & Ada.Strings.Unbounded.To_String (Item.Data);
      end if;
   end loop;

   Discord.Transport.WebSocket.AWS.Close
     (Socket, Reason => "probe complete");
end Gateway_Transport_Probe;
