with Ada.Strings.Unbounded;
with Discord.JSON;
with Discord.Types.Optional;
with Discord.Types.Snowflakes;

package Discord.Models.Users is
   type User is record
      Id            : Discord.Types.Snowflakes.Snowflake;
      Username      : Ada.Strings.Unbounded.Unbounded_String;
      Discriminator : Ada.Strings.Unbounded.Unbounded_String;
      Global_Name   : Discord.Types.Optional.Optional_String;
      Avatar        : Discord.Types.Optional.Optional_String;
      Bot           : Discord.Types.Optional.Optional_Boolean;
      System_User   : Discord.Types.Optional.Optional_Boolean;
   end record;

   function Decode
     (Item : Discord.JSON.Value;
      Path : String := "$")
      return User;

   function Decode (Document : String) return User;
end Discord.Models.Users;
