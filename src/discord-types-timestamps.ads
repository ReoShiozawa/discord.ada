with Ada.Calendar;

package Discord.Types.Timestamps is
   subtype Timestamp is Ada.Calendar.Time;

   function Parse (Value : String) return Timestamp;
   function Image (Value : Timestamp) return String;
end Discord.Types.Timestamps;
