with Discord.JSON.Decode;

package body Discord.Models.Guilds is
   function Decode
     (Item : Discord.JSON.Value;
      Path : String := "$")
      return Guild
   is
   begin
      Discord.JSON.Decode.Require_Object (Item, Path);
      return
        (Id =>
           Discord.JSON.Decode.Required_Snowflake (Item, "id", Path),
         Name =>
           Discord.JSON.Decode.Optional_String (Item, "name", Path),
         Unavailable =>
           Discord.JSON.Decode.Optional_Boolean
             (Item, "unavailable", Path),
         Raw_Data => Item);
   end Decode;

   function Decode (Document : String) return Guild is
     (Decode (Discord.JSON.Parse (Document)));
end Discord.Models.Guilds;
