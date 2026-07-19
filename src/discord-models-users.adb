with Discord.JSON.Decode;

package body Discord.Models.Users is
   function Decode
     (Item : Discord.JSON.Value;
      Path : String := "$")
      return User
   is
   begin
      Discord.JSON.Decode.Require_Object (Item, Path);

      return
        (Id =>
           Discord.JSON.Decode.Required_Snowflake (Item, "id", Path),
         Username =>
           Ada.Strings.Unbounded.To_Unbounded_String
             (Discord.JSON.Decode.Required_String (Item, "username", Path)),
         Discriminator =>
           Ada.Strings.Unbounded.To_Unbounded_String
             (Discord.JSON.Decode.Required_String
                (Item, "discriminator", Path)),
         Global_Name =>
           Discord.JSON.Decode.Required_Nullable_String
             (Item, "global_name", Path),
         Avatar =>
           Discord.JSON.Decode.Required_Nullable_String
             (Item, "avatar", Path),
         Bot =>
           Discord.JSON.Decode.Optional_Boolean (Item, "bot", Path),
         System_User =>
           Discord.JSON.Decode.Optional_Boolean (Item, "system", Path));
   end Decode;

   function Decode (Document : String) return User is
   begin
      return Decode (Discord.JSON.Parse (Document));
   end Decode;
end Discord.Models.Users;
