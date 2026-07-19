with Discord.JSON.Decode;

package body Discord.Models.Channels is
   function Decode
     (Item : Discord.JSON.Value;
      Path : String := "$")
      return Channel
   is
   begin
      Discord.JSON.Decode.Require_Object (Item, Path);

      return
        (Id =>
           Discord.JSON.Decode.Required_Snowflake (Item, "id", Path),
         Kind =>
           Discord.JSON.Decode.Required_Integer (Item, "type", Path),
         Guild_Id =>
           Discord.JSON.Decode.Optional_Snowflake (Item, "guild_id", Path),
         Position =>
           Discord.JSON.Decode.Optional_Integer (Item, "position", Path),
         Name =>
           Discord.JSON.Decode.Optional_String (Item, "name", Path),
         Parent_Id =>
           Discord.JSON.Decode.Optional_Snowflake (Item, "parent_id", Path));
   end Decode;

   function Decode (Document : String) return Channel is
   begin
      return Decode (Discord.JSON.Parse (Document));
   end Decode;
end Discord.Models.Channels;
