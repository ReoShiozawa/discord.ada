with Discord.JSON;
with Discord.Types.Optional;
with Discord.Types.Snowflakes;

package Discord.Models.Guilds is
   type Guild is record
      Id          : Discord.Types.Snowflakes.Snowflake;
      Name        : Discord.Types.Optional.Optional_String;
      Unavailable : Discord.Types.Optional.Optional_Boolean;
      Raw_Data    : Discord.JSON.Value := Discord.JSON.Null_Value;
   end record;

   function Decode
     (Item : Discord.JSON.Value;
      Path : String := "$")
      return Guild;

   function Decode (Document : String) return Guild;
end Discord.Models.Guilds;
