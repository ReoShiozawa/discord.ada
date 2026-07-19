with Ada.Calendar.Formatting;
with Ada.Calendar.Time_Zones;
with Discord.Errors;

package body Discord.Types.Timestamps is
   function Parse (Value : String) return Timestamp is
      use Ada.Calendar;
      use Ada.Calendar.Formatting;

      function Number (First : Positive; Last : Positive) return Natural is
      begin
         if Last > Value'Last or else First > Last then
            raise Constraint_Error;
         end if;

         for Position in First .. Last loop
            if Value (Position) not in '0' .. '9' then
               raise Constraint_Error;
            end if;
         end loop;

         return Natural'Value (Value (First .. Last));
      end Number;

      Separator : Natural := 0;
      Fraction  : Second_Duration := 0.0;
      Zone      : Ada.Calendar.Time_Zones.Time_Offset := 0;
   begin
      if Value'First /= 1
        or else Value'Length < 20
        or else Value (5) /= '-'
        or else Value (8) /= '-'
        or else Value (11) not in 'T' | 't' | ' '
        or else Value (14) /= ':'
        or else Value (17) /= ':'
      then
         raise Constraint_Error;
      end if;

      for Position in 20 .. Value'Last loop
         if Value (Position) in 'Z' | 'z' | '+' | '-' then
            Separator := Position;
            exit;
         end if;
      end loop;

      if Separator = 0 then
         raise Constraint_Error;
      end if;

      if Value (20) = '.' then
         if Separator = 21 then
            raise Constraint_Error;
         end if;

         for Position in 21 .. Separator - 1 loop
            if Value (Position) not in '0' .. '9' then
               raise Constraint_Error;
            end if;
         end loop;

         Fraction :=
           Second_Duration
             (Long_Float'Value
                ("0." & Value (21 .. Separator - 1)));
      elsif Separator /= 20 then
         raise Constraint_Error;
      end if;

      if Value (Separator) in 'Z' | 'z' then
         if Separator /= Value'Last then
            raise Constraint_Error;
         end if;
      else
         if Separator + 5 /= Value'Last
           or else Value (Separator + 3) /= ':'
         then
            raise Constraint_Error;
         end if;

         declare
            Minutes : constant Natural :=
              Number (Separator + 1, Separator + 2) * 60
              + Number (Separator + 4, Separator + 5);
         begin
            if Minutes > 14 * 60
              or else Number (Separator + 4, Separator + 5) > 59
            then
               raise Constraint_Error;
            end if;

            Zone :=
              Ada.Calendar.Time_Zones.Time_Offset
                (if Value (Separator) = '+' then Minutes else -Minutes);
         end;
      end if;

      return
        Ada.Calendar.Formatting.Time_Of
          (Year       => Year_Number (Number (1, 4)),
           Month      => Month_Number (Number (6, 7)),
           Day        => Day_Number (Number (9, 10)),
           Hour       => Hour_Number (Number (12, 13)),
           Minute     => Minute_Number (Number (15, 16)),
           Second     => Second_Number (Number (18, 19)),
           Sub_Second => Fraction,
           Time_Zone  => Zone);
   exception
      when Constraint_Error | Time_Error =>
         raise Discord.Errors.Decode_Error with
           "invalid RFC 3339 timestamp: " & Value;
   end Parse;

   function Image (Value : Timestamp) return String is
      Result : constant String :=
        Ada.Calendar.Formatting.Image
          (Date                  => Value,
           Include_Time_Fraction => True,
           Time_Zone             => 0);
   begin
      return
        Result (Result'First .. Result'First + 9)
        & "T"
        & Result (Result'First + 11 .. Result'Last)
        & "Z";
   end Image;
end Discord.Types.Timestamps;
