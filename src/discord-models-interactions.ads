with Ada.Strings.Unbounded;
with Discord.JSON;
with Discord.Types.Optional;
with Discord.Types.Snowflakes;

package Discord.Models.Interactions is
   type Interaction is record
      Id             : Discord.Types.Snowflakes.Snowflake;
      Application_Id : Discord.Types.Snowflakes.Snowflake;
      Kind           : Integer;
      Token          : Ada.Strings.Unbounded.Unbounded_String;
      Guild_Id       : Discord.Types.Optional.Optional_Snowflake;
      Channel_Id     : Discord.Types.Optional.Optional_Snowflake;
      Data           : Discord.JSON.Value := Discord.JSON.Null_Value;
      Raw_Data       : Discord.JSON.Value := Discord.JSON.Null_Value;
   end record;

   function Decode
     (Item : Discord.JSON.Value;
      Path : String := "$")
      return Interaction;

   function Decode (Document : String) return Interaction;
end Discord.Models.Interactions;
