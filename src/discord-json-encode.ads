with Discord.Types.Optional;
with Discord.Types.Snowflakes;

package Discord.JSON.Encode is
   procedure Set
     (Object : in out Discord.JSON.Value;
      Name   : String;
      Item   : Discord.Types.Snowflakes.Snowflake);

   procedure Set
     (Object : in out Discord.JSON.Value;
      Name   : String;
      Item   : Discord.Types.Optional.Optional_String);

   procedure Set
     (Object : in out Discord.JSON.Value;
      Name   : String;
      Item   : Discord.Types.Optional.Optional_Boolean);

   procedure Set
     (Object : in out Discord.JSON.Value;
      Name   : String;
      Item   : Discord.Types.Optional.Optional_Integer);
end Discord.JSON.Encode;
