with Discord.JSON.Decode;

package body Discord.Models.Interactions is
   function Decode
     (Item : Discord.JSON.Value;
      Path : String := "$")
      return Interaction
   is
      Event_Data : Discord.JSON.Value := Discord.JSON.Null_Value;
   begin
      Discord.JSON.Decode.Require_Object (Item, Path);
      if Discord.JSON.Has_Field (Item, "data") then
         Event_Data := Discord.JSON.Field (Item, "data");
      end if;

      return
        (Id =>
           Discord.JSON.Decode.Required_Snowflake (Item, "id", Path),
         Application_Id =>
           Discord.JSON.Decode.Required_Snowflake
             (Item, "application_id", Path),
         Kind =>
           Discord.JSON.Decode.Required_Integer (Item, "type", Path),
         Token =>
           Ada.Strings.Unbounded.To_Unbounded_String
             (Discord.JSON.Decode.Required_String (Item, "token", Path)),
         Guild_Id =>
           Discord.JSON.Decode.Optional_Snowflake
             (Item, "guild_id", Path),
         Channel_Id =>
           Discord.JSON.Decode.Optional_Snowflake
             (Item, "channel_id", Path),
         Data     => Event_Data,
         Raw_Data => Item);
   end Decode;

   function Decode (Document : String) return Interaction is
     (Decode (Discord.JSON.Parse (Document)));
end Discord.Models.Interactions;
