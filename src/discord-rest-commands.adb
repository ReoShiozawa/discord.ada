with Ada.Exceptions;
with Ada.Strings.Unbounded;
with Discord.REST.Routes;
with Discord.Transport.HTTP;

package body Discord.REST.Commands is
   use type Discord.JSON.Value_Kind;

   function Bulk_Overwrite_Guild_Commands
     (This           : in out Discord.REST.Client;
      Application_Id : Discord.Types.Snowflakes.Snowflake;
      Guild_Id       : Discord.Types.Snowflakes.Snowflake;
      Commands       : Discord.JSON.Value)
      return Discord.REST.JSON_Result
   is
      Result : Discord.REST.Result;
   begin
      if Discord.JSON.Kind (Commands) /= Discord.JSON.Array_Kind then
         return
           (Success => False,
            Error   =>
              Discord.REST.Invalid_Response_Error
                ("commands payload must be a JSON array"));
      end if;

      Result :=
        Discord.REST.Perform
          (This,
           Discord.Transport.HTTP.HTTP_Put,
           "/applications/"
           & Discord.REST.Routes.Snowflake_Path (Application_Id)
           & "/guilds/"
           & Discord.REST.Routes.Snowflake_Path (Guild_Id)
           & "/commands",
           Discord.JSON.Serialize (Commands));

      if not Result.Success then
         return (Success => False, Error => Result.Error);
      end if;

      return
        (Success => True,
         Item    =>
           Discord.JSON.Parse
             (Ada.Strings.Unbounded.To_String (Result.Response.Content)));
   exception
      when Error : others =>
         return
           (Success => False,
            Error   =>
              Discord.REST.Invalid_Response_Error
                ("could not decode registered commands: "
                 & Ada.Exceptions.Exception_Name (Error)));
   end Bulk_Overwrite_Guild_Commands;
end Discord.REST.Commands;
