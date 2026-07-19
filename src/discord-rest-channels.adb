with Ada.Exceptions;
with Ada.Strings.Unbounded;
with Discord.REST.Routes;
with Discord.Transport.HTTP;

package body Discord.REST.Channels is
   function Get_Channel
     (This       : in out Discord.REST.Client;
      Channel_Id : Discord.Types.Snowflakes.Snowflake)
      return Channel_Result
   is
      Result : constant Discord.REST.Result :=
        Discord.REST.Perform
          (This,
           Discord.Transport.HTTP.HTTP_Get,
           "/channels/"
           & Discord.REST.Routes.Snowflake_Path (Channel_Id));
   begin
      if not Result.Success then
         return (Success => False, Error => Result.Error);
      end if;

      return
        (Success => True,
         Item    =>
           Discord.Models.Channels.Decode
             (Ada.Strings.Unbounded.To_String (Result.Response.Content)));
   exception
      when Error : others =>
         return
           (Success => False,
            Error   =>
              Discord.REST.Invalid_Response_Error
                ("could not decode channel: "
                 & Ada.Exceptions.Exception_Name (Error)));
   end Get_Channel;
end Discord.REST.Channels;
