with Discord.JSON.Decode;

package body Discord.Models.Messages is
   function Decode
     (Item : Discord.JSON.Value;
      Path : String := "$")
      return Message
   is
   begin
      Discord.JSON.Decode.Require_Object (Item, Path);

      return
        (Id =>
           Discord.JSON.Decode.Required_Snowflake (Item, "id", Path),
         Channel_Id =>
           Discord.JSON.Decode.Required_Snowflake
             (Item, "channel_id", Path),
         Author =>
           Discord.Models.Users.Decode
             (Discord.JSON.Decode.Required_Field (Item, "author", Path),
              Path & ".author"),
         Content =>
           Ada.Strings.Unbounded.To_Unbounded_String
             (Discord.JSON.Decode.Required_String (Item, "content", Path)),
         Timestamp =>
           Discord.JSON.Decode.Required_Timestamp
             (Item, "timestamp", Path),
         Edited_Timestamp =>
           Discord.JSON.Decode.Optional_Timestamp
             (Item, "edited_timestamp", Path),
         TTS =>
           Discord.JSON.Decode.Required_Boolean (Item, "tts", Path),
         Mention_Everyone =>
           Discord.JSON.Decode.Required_Boolean
             (Item, "mention_everyone", Path),
         Pinned =>
           Discord.JSON.Decode.Required_Boolean (Item, "pinned", Path),
         Kind =>
           Discord.JSON.Decode.Required_Integer (Item, "type", Path));
   end Decode;

   function Decode (Document : String) return Message is
   begin
      return Decode (Discord.JSON.Parse (Document));
   end Decode;
end Discord.Models.Messages;
