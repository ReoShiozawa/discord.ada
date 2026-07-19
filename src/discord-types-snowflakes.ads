with Ada.Calendar;
with Interfaces;

package Discord.Types.Snowflakes is
   type Snowflake is new Interfaces.Unsigned_64;

   Invalid_Snowflake : constant Snowflake := 0;

   function Parse (Value : String) return Snowflake;
   function Image (Value : Snowflake) return String;
   function Created_At (Value : Snowflake) return Ada.Calendar.Time;
end Discord.Types.Snowflakes;
