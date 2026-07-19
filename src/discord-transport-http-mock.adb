with Discord.Errors;

package body Discord.Transport.HTTP.Mock is
   overriding function Execute
     (This : in out Transport;
      Item : Discord.Transport.HTTP.Request)
      return Discord.Transport.HTTP.Response
   is
   begin
      if Item.Cancel /= null and then Item.Cancel.Is_Cancelled then
         raise Discord.Errors.Transport_Error with "HTTP request cancelled";
      end if;

      This.Requests.Append (Item);

      if This.Responses.Is_Empty then
         raise Discord.Errors.Transport_Error with
           "mock HTTP transport has no queued response";
      end if;

      declare
         Result : constant Discord.Transport.HTTP.Response :=
           This.Responses.First_Element;
      begin
         This.Responses.Delete_First;
         return Result;
      end;
   end Execute;

   procedure Enqueue
     (This : in out Transport;
      Item : Discord.Transport.HTTP.Response)
   is
   begin
      This.Responses.Append (Item);
   end Enqueue;

   procedure Clear (This : in out Transport) is
   begin
      This.Requests.Clear;
      This.Responses.Clear;
   end Clear;

   function Request_Count (This : Transport) return Natural is
     (Natural (This.Requests.Length));

   function Recorded_Request
     (This  : Transport;
      Index : Positive)
      return Discord.Transport.HTTP.Request
   is
     (This.Requests.Element (Index));
end Discord.Transport.HTTP.Mock;
