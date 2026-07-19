with Discord.JSON;
with Discord.Types.Optional;
with Discord.Types.Snowflakes;

package Discord.Models.Channels is
   type Channel is record
      Id        : Discord.Types.Snowflakes.Snowflake;
      Kind      : Integer;
      Guild_Id  : Discord.Types.Optional.Optional_Snowflake;
      Position  : Discord.Types.Optional.Optional_Integer;
      Name      : Discord.Types.Optional.Optional_String;
      Parent_Id : Discord.Types.Optional.Optional_Snowflake;
   end record;

   function Decode
     (Item : Discord.JSON.Value;
      Path : String := "$")
      return Channel;

   function Decode (Document : String) return Channel;
end Discord.Models.Channels;
