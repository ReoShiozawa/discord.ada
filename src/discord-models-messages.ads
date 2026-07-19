with Ada.Strings.Unbounded;
with Discord.JSON;
with Discord.Models.Users;
with Discord.Types.Optional;
with Discord.Types.Snowflakes;
with Discord.Types.Timestamps;

package Discord.Models.Messages is
   type Message is record
      Id               : Discord.Types.Snowflakes.Snowflake;
      Channel_Id       : Discord.Types.Snowflakes.Snowflake;
      Author           : Discord.Models.Users.User;
      Content          : Ada.Strings.Unbounded.Unbounded_String;
      Timestamp        : Discord.Types.Timestamps.Timestamp;
      Edited_Timestamp : Discord.Types.Optional.Optional_Timestamp;
      TTS              : Boolean;
      Mention_Everyone : Boolean;
      Pinned           : Boolean;
      Kind             : Integer;
   end record;

   function Decode
     (Item : Discord.JSON.Value;
      Path : String := "$")
      return Message;

   function Decode (Document : String) return Message;
end Discord.Models.Messages;
