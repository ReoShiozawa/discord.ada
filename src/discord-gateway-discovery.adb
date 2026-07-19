with Ada.Exceptions;
with Discord.JSON;
with Discord.Transport.HTTP;

package body Discord.Gateway.Discovery is
   use type Discord.JSON.Value_Kind;

   function Integer_Field
     (Object  : Discord.JSON.Value;
      Name    : String;
      Default : Integer)
      return Integer
   is
   begin
      if not Discord.JSON.Has_Field (Object, Name) then
         return Default;
      elsif Discord.JSON.Kind (Discord.JSON.Field (Object, Name))
        /= Discord.JSON.Integer_Kind
      then
         raise Constraint_Error with Name & " must be an integer";
      end if;
      return Discord.JSON.As_Integer (Discord.JSON.Field (Object, Name));
   end Integer_Field;

   function Get_Gateway
     (Client : in out Discord.REST.Client;
      Bot    : Boolean := True)
      return Result
   is
      use Ada.Strings.Unbounded;
      HTTP_Result : constant Discord.REST.Result :=
        Discord.REST.Perform
          (Client,
           Discord.Transport.HTTP.HTTP_Get,
           (if Bot then "/gateway/bot" else "/gateway"),
           Authenticated => Bot);
   begin
      if not HTTP_Result.Success then
         return (Success => False, Error => HTTP_Result.Error);
      end if;

      declare
         Root : constant Discord.JSON.Value :=
           Discord.JSON.Parse (To_String (HTTP_Result.Response.Content));
         Info : Gateway_Info;
      begin
         if Discord.JSON.Kind (Root) /= Discord.JSON.Object_Kind
           or else not Discord.JSON.Has_Field (Root, "url")
           or else Discord.JSON.Kind (Discord.JSON.Field (Root, "url"))
             /= Discord.JSON.String_Kind
         then
            return
              (Success => False,
               Error   => Discord.REST.Invalid_Response_Error
                 ("Get Gateway response does not contain a string URL"));
         end if;

         Info.URL := To_Unbounded_String
           (Discord.JSON.As_String (Discord.JSON.Field (Root, "url")));

         if Bot then
            Info.Recommended_Shards := Positive'Max
              (1, Integer_Field (Root, "shards", 1));

            if Discord.JSON.Has_Field (Root, "session_start_limit") then
               declare
                  Limits : constant Discord.JSON.Value :=
                    Discord.JSON.Field (Root, "session_start_limit");
               begin
                  if Discord.JSON.Kind (Limits)
                    /= Discord.JSON.Object_Kind
                  then
                     raise Constraint_Error with
                       "session_start_limit must be an object";
                  end if;
                  Info.Session_Start.Total := Natural'Max
                    (0, Integer_Field (Limits, "total", 0));
                  Info.Session_Start.Remaining := Natural'Max
                    (0, Integer_Field (Limits, "remaining", 0));
                  Info.Session_Start.Reset_After :=
                    Duration (Integer_Field (Limits, "reset_after", 0))
                    / 1_000;
                  Info.Session_Start.Max_Concurrency := Positive'Max
                    (1, Integer_Field (Limits, "max_concurrency", 1));
                  Info.Has_Session_Limits := True;
               end;
            end if;
         end if;

         return (Success => True, Info => Info);
      end;
   exception
      when Error : others =>
         return
           (Success => False,
            Error   => Discord.REST.Invalid_Response_Error
              ("invalid Get Gateway response: "
               & Ada.Exceptions.Exception_Message (Error)));
   end Get_Gateway;
end Discord.Gateway.Discovery;
