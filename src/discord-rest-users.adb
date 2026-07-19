with Ada.Exceptions;
with Ada.Strings.Unbounded;
with Discord.Transport.HTTP;

package body Discord.REST.Users is
   function Get_Current_User
     (This : in out Discord.REST.Client)
      return User_Result
   is
      Result : constant Discord.REST.Result :=
        Discord.REST.Perform
          (This, Discord.Transport.HTTP.HTTP_Get, "/users/@me");
   begin
      if not Result.Success then
         return (Success => False, Error => Result.Error);
      end if;

      return
        (Success => True,
         Item    =>
           Discord.Models.Users.Decode
             (Ada.Strings.Unbounded.To_String (Result.Response.Content)));
   exception
      when Error : others =>
         return
           (Success => False,
            Error   =>
              Discord.REST.Invalid_Response_Error
                ("could not decode current user: "
                 & Ada.Exceptions.Exception_Name (Error)));
   end Get_Current_User;
end Discord.REST.Users;
