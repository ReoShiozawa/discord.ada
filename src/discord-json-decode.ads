with Discord.Types.Optional;
with Discord.Types.Snowflakes;
with Discord.Types.Timestamps;

package Discord.JSON.Decode is
   procedure Require_Object
     (Item : Discord.JSON.Value;
      Path : String := "$");

   function Required_Field
     (Item : Discord.JSON.Value;
      Name : String;
      Path : String := "$")
      return Discord.JSON.Value;

   function Required_String
     (Item : Discord.JSON.Value;
      Name : String;
      Path : String := "$")
      return String;

   function Required_Nullable_String
     (Item : Discord.JSON.Value;
      Name : String;
      Path : String := "$")
      return Discord.Types.Optional.Optional_String;

   function Required_Boolean
     (Item : Discord.JSON.Value;
      Name : String;
      Path : String := "$")
      return Boolean;

   function Required_Integer
     (Item : Discord.JSON.Value;
      Name : String;
      Path : String := "$")
      return Integer;

   function Required_Snowflake
     (Item : Discord.JSON.Value;
      Name : String;
      Path : String := "$")
      return Discord.Types.Snowflakes.Snowflake;

   function Optional_String
     (Item : Discord.JSON.Value;
      Name : String;
      Path : String := "$")
      return Discord.Types.Optional.Optional_String;

   function Optional_Boolean
     (Item : Discord.JSON.Value;
      Name : String;
      Path : String := "$")
      return Discord.Types.Optional.Optional_Boolean;

   function Optional_Integer
     (Item : Discord.JSON.Value;
      Name : String;
      Path : String := "$")
      return Discord.Types.Optional.Optional_Integer;

   function Optional_Snowflake
     (Item : Discord.JSON.Value;
      Name : String;
      Path : String := "$")
      return Discord.Types.Optional.Optional_Snowflake;

   function Required_Timestamp
     (Item : Discord.JSON.Value;
      Name : String;
      Path : String := "$")
      return Discord.Types.Timestamps.Timestamp;

   function Optional_Timestamp
     (Item : Discord.JSON.Value;
      Name : String;
      Path : String := "$")
      return Discord.Types.Optional.Optional_Timestamp;
end Discord.JSON.Decode;
