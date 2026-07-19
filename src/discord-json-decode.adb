with Discord.Errors;

package body Discord.JSON.Decode is
   function Field_Path (Path : String; Name : String) return String is
     (Path & "." & Name);

   procedure Require_Object
     (Item : Discord.JSON.Value;
      Path : String := "$")
   is
   begin
      if Discord.JSON.Kind (Item) /= Discord.JSON.Object_Kind then
         raise Discord.Errors.Decode_Error with
           Path & ": expected JSON object";
      end if;
   end Require_Object;

   function Required_Field
     (Item : Discord.JSON.Value;
      Name : String;
      Path : String := "$")
      return Discord.JSON.Value
   is
   begin
      Require_Object (Item, Path);

      if not Discord.JSON.Has_Field (Item, Name) then
         raise Discord.Errors.Decode_Error with
           Field_Path (Path, Name) & ": required field is missing";
      end if;

      return Discord.JSON.Field (Item, Name);
   end Required_Field;

   function Required_String
     (Item : Discord.JSON.Value;
      Name : String;
      Path : String := "$")
      return String
   is
      Field_Value : constant Discord.JSON.Value :=
        Required_Field (Item, Name, Path);
   begin
      if Discord.JSON.Kind (Field_Value) /= Discord.JSON.String_Kind then
         raise Discord.Errors.Decode_Error with
           Field_Path (Path, Name) & ": expected string";
      end if;

      return Discord.JSON.As_String (Field_Value);
   end Required_String;

   function Required_Nullable_String
     (Item : Discord.JSON.Value;
      Name : String;
      Path : String := "$")
      return Discord.Types.Optional.Optional_String
   is
      Field_Value : constant Discord.JSON.Value :=
        Required_Field (Item, Name, Path);
   begin
      if Discord.JSON.Is_Null (Field_Value) then
         return (State => Discord.Types.Optional.Null_Value);
      elsif Discord.JSON.Kind (Field_Value) /= Discord.JSON.String_Kind then
         raise Discord.Errors.Decode_Error with
           Field_Path (Path, Name) & ": expected string or null";
      end if;

      return Discord.Types.Optional.Present_Value
        (Discord.JSON.As_String (Field_Value));
   end Required_Nullable_String;

   function Required_Boolean
     (Item : Discord.JSON.Value;
      Name : String;
      Path : String := "$")
      return Boolean
   is
      Field_Value : constant Discord.JSON.Value :=
        Required_Field (Item, Name, Path);
   begin
      if Discord.JSON.Kind (Field_Value) /= Discord.JSON.Boolean_Kind then
         raise Discord.Errors.Decode_Error with
           Field_Path (Path, Name) & ": expected boolean";
      end if;

      return Discord.JSON.As_Boolean (Field_Value);
   end Required_Boolean;

   function Required_Integer
     (Item : Discord.JSON.Value;
      Name : String;
      Path : String := "$")
      return Integer
   is
      Field_Value : constant Discord.JSON.Value :=
        Required_Field (Item, Name, Path);
   begin
      if Discord.JSON.Kind (Field_Value) /= Discord.JSON.Integer_Kind then
         raise Discord.Errors.Decode_Error with
           Field_Path (Path, Name) & ": expected integer";
      end if;

      return Discord.JSON.As_Integer (Field_Value);
   end Required_Integer;

   function Required_Snowflake
     (Item : Discord.JSON.Value;
      Name : String;
      Path : String := "$")
      return Discord.Types.Snowflakes.Snowflake
   is
   begin
      return Discord.Types.Snowflakes.Parse
        (Required_String (Item, Name, Path));
   exception
      when Discord.Errors.Decode_Error =>
         raise Discord.Errors.Decode_Error with
           Field_Path (Path, Name) & ": invalid snowflake";
   end Required_Snowflake;

   function Optional_String
     (Item : Discord.JSON.Value;
      Name : String;
      Path : String := "$")
      return Discord.Types.Optional.Optional_String
   is
   begin
      Require_Object (Item, Path);

      if not Discord.JSON.Has_Field (Item, Name) then
         return (State => Discord.Types.Optional.Missing);
      end if;

      declare
         Field_Value : constant Discord.JSON.Value :=
           Discord.JSON.Field (Item, Name);
      begin
         if Discord.JSON.Is_Null (Field_Value) then
            return (State => Discord.Types.Optional.Null_Value);
         elsif Discord.JSON.Kind (Field_Value) /= Discord.JSON.String_Kind then
            raise Discord.Errors.Decode_Error with
              Field_Path (Path, Name) & ": expected string or null";
         end if;

         return Discord.Types.Optional.Present_Value
           (Discord.JSON.As_String (Field_Value));
      end;
   end Optional_String;

   function Optional_Boolean
     (Item : Discord.JSON.Value;
      Name : String;
      Path : String := "$")
      return Discord.Types.Optional.Optional_Boolean
   is
   begin
      Require_Object (Item, Path);

      if not Discord.JSON.Has_Field (Item, Name) then
         return (State => Discord.Types.Optional.Missing);
      end if;

      declare
         Field_Value : constant Discord.JSON.Value :=
           Discord.JSON.Field (Item, Name);
      begin
         if Discord.JSON.Is_Null (Field_Value) then
            return (State => Discord.Types.Optional.Null_Value);
         elsif
           Discord.JSON.Kind (Field_Value) /= Discord.JSON.Boolean_Kind
         then
            raise Discord.Errors.Decode_Error with
              Field_Path (Path, Name) & ": expected boolean or null";
         end if;

         return Discord.Types.Optional.Present_Value
           (Discord.JSON.As_Boolean (Field_Value));
      end;
   end Optional_Boolean;

   function Optional_Integer
     (Item : Discord.JSON.Value;
      Name : String;
      Path : String := "$")
      return Discord.Types.Optional.Optional_Integer
   is
   begin
      Require_Object (Item, Path);

      if not Discord.JSON.Has_Field (Item, Name) then
         return (State => Discord.Types.Optional.Missing);
      end if;

      declare
         Field_Value : constant Discord.JSON.Value :=
           Discord.JSON.Field (Item, Name);
      begin
         if Discord.JSON.Is_Null (Field_Value) then
            return (State => Discord.Types.Optional.Null_Value);
         elsif
           Discord.JSON.Kind (Field_Value) /= Discord.JSON.Integer_Kind
         then
            raise Discord.Errors.Decode_Error with
              Field_Path (Path, Name) & ": expected integer or null";
         end if;

         return Discord.Types.Optional.Present_Value
           (Discord.JSON.As_Integer (Field_Value));
      end;
   end Optional_Integer;

   function Optional_Snowflake
     (Item : Discord.JSON.Value;
      Name : String;
      Path : String := "$")
      return Discord.Types.Optional.Optional_Snowflake
   is
   begin
      Require_Object (Item, Path);

      if not Discord.JSON.Has_Field (Item, Name) then
         return (State => Discord.Types.Optional.Missing);
      end if;

      declare
         Field_Value : constant Discord.JSON.Value :=
           Discord.JSON.Field (Item, Name);
      begin
         if Discord.JSON.Is_Null (Field_Value) then
            return (State => Discord.Types.Optional.Null_Value);
         elsif Discord.JSON.Kind (Field_Value) /= Discord.JSON.String_Kind then
            raise Discord.Errors.Decode_Error with
              Field_Path (Path, Name) & ": expected snowflake string or null";
         end if;

         return Discord.Types.Optional.Present_Value
           (Discord.Types.Snowflakes.Parse
              (Discord.JSON.As_String (Field_Value)));
      exception
         when Discord.Errors.Decode_Error =>
            raise Discord.Errors.Decode_Error with
              Field_Path (Path, Name) & ": invalid snowflake";
      end;
   end Optional_Snowflake;

   function Required_Timestamp
     (Item : Discord.JSON.Value;
      Name : String;
      Path : String := "$")
      return Discord.Types.Timestamps.Timestamp
   is
   begin
      return Discord.Types.Timestamps.Parse
        (Required_String (Item, Name, Path));
   exception
      when Discord.Errors.Decode_Error =>
         raise Discord.Errors.Decode_Error with
           Field_Path (Path, Name) & ": invalid timestamp";
   end Required_Timestamp;

   function Optional_Timestamp
     (Item : Discord.JSON.Value;
      Name : String;
      Path : String := "$")
      return Discord.Types.Optional.Optional_Timestamp
   is
   begin
      Require_Object (Item, Path);

      if not Discord.JSON.Has_Field (Item, Name) then
         return (State => Discord.Types.Optional.Missing);
      end if;

      declare
         Field_Value : constant Discord.JSON.Value :=
           Discord.JSON.Field (Item, Name);
      begin
         if Discord.JSON.Is_Null (Field_Value) then
            return (State => Discord.Types.Optional.Null_Value);
         elsif Discord.JSON.Kind (Field_Value) /= Discord.JSON.String_Kind then
            raise Discord.Errors.Decode_Error with
              Field_Path (Path, Name) & ": expected timestamp or null";
         end if;

         return Discord.Types.Optional.Present_Value
           (Discord.Types.Timestamps.Parse
              (Discord.JSON.As_String (Field_Value)));
      exception
         when Discord.Errors.Decode_Error =>
            raise Discord.Errors.Decode_Error with
              Field_Path (Path, Name) & ": invalid timestamp";
      end;
   end Optional_Timestamp;
end Discord.JSON.Decode;
