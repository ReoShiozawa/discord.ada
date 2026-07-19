package body Discord.Types.Optional is
   function Present_Value (Value : String) return Optional_String is
   begin
      return
        (State => Present,
         Value => Ada.Strings.Unbounded.To_Unbounded_String (Value));
   end Present_Value;

   function Present_Value (Value : Boolean) return Optional_Boolean is
   begin
      return (State => Present, Value => Value);
   end Present_Value;

   function Present_Value (Value : Integer) return Optional_Integer is
   begin
      return (State => Present, Value => Value);
   end Present_Value;

   function Present_Value
     (Value : Discord.Types.Snowflakes.Snowflake)
      return Optional_Snowflake
   is
   begin
      return (State => Present, Value => Value);
   end Present_Value;

   function Present_Value
     (Value : Discord.Types.Timestamps.Timestamp)
      return Optional_Timestamp
   is
   begin
      return (State => Present, Value => Value);
   end Present_Value;

   function Is_Missing (Value : Optional_String) return Boolean is
     (Value.State = Missing);

   function Is_Missing (Value : Optional_Boolean) return Boolean is
     (Value.State = Missing);

   function Is_Missing (Value : Optional_Integer) return Boolean is
     (Value.State = Missing);

   function Is_Missing (Value : Optional_Snowflake) return Boolean is
     (Value.State = Missing);

   function Is_Missing (Value : Optional_Timestamp) return Boolean is
     (Value.State = Missing);
end Discord.Types.Optional;
