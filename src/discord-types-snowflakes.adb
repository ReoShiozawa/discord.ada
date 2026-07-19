with Ada.Strings;
with Ada.Strings.Fixed;
with Discord.Errors;

package body Discord.Types.Snowflakes is
   use type Ada.Calendar.Time;

   Discord_Epoch : constant Ada.Calendar.Time :=
     Ada.Calendar.Time_Of
       (Year  => 2015,
        Month => 1,
        Day   => 1);

   function Parse (Value : String) return Snowflake is
   begin
      if Value'Length = 0 then
         raise Discord.Errors.Decode_Error with "snowflake must not be empty";
      end if;

      for Character_Of_Value of Value loop
         if Character_Of_Value not in '0' .. '9' then
            raise Discord.Errors.Decode_Error with
              "snowflake must contain decimal digits only";
         end if;
      end loop;

      return Snowflake (Interfaces.Unsigned_64'Value (Value));
   exception
      when Constraint_Error =>
         raise Discord.Errors.Decode_Error with
           "snowflake is outside the unsigned 64-bit range";
   end Parse;

   function Image (Value : Snowflake) return String is
   begin
      return Ada.Strings.Fixed.Trim
        (Interfaces.Unsigned_64'Image (Interfaces.Unsigned_64 (Value)),
         Ada.Strings.Both);
   end Image;

   function Created_At (Value : Snowflake) return Ada.Calendar.Time is
      Milliseconds : constant Interfaces.Unsigned_64 :=
        Interfaces.Shift_Right (Interfaces.Unsigned_64 (Value), 22);
   begin
      return Discord_Epoch
        + Duration (Long_Long_Integer (Milliseconds)) / 1_000;
   end Created_At;
end Discord.Types.Snowflakes;
