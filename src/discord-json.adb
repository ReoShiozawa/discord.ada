with Discord.Errors;

package body Discord.JSON is
   function Parse (Document : String) return Value is
      Result : constant GNATCOLL.JSON.Read_Result :=
        GNATCOLL.JSON.Read (Document);
   begin
      if not Result.Success then
         raise Discord.Errors.Decode_Error with
           GNATCOLL.JSON.Format_Parsing_Error (Result.Error);
      end if;

      return (Data => Result.Value);
   end Parse;

   function Serialize
     (Item : Value;
      Compact : Boolean := True)
      return String
   is
   begin
      return GNATCOLL.JSON.Write (Item.Data, Compact);
   end Serialize;

   function Null_Value return Value is
     (Data => GNATCOLL.JSON.Create);

   function Create (Item : Boolean) return Value is
     (Data => GNATCOLL.JSON.Create (Item));

   function Create (Item : Integer) return Value is
     (Data => GNATCOLL.JSON.Create (Item));

   function Create (Item : Long_Long_Integer) return Value is
     (Data => GNATCOLL.JSON.Create (Item));

   function Create (Item : Long_Float) return Value is
     (Data => GNATCOLL.JSON.Create (Item));

   function Create (Item : String) return Value is
     (Data => GNATCOLL.JSON.Create (Item));

   function Create_Object return Value is
     (Data => GNATCOLL.JSON.Create_Object);

   function Create_Array return Value is
     (Data => GNATCOLL.JSON.Create (GNATCOLL.JSON.Empty_Array));

   function Kind (Item : Value) return Value_Kind is
   begin
      case GNATCOLL.JSON.Kind (Item.Data) is
         when GNATCOLL.JSON.JSON_Null_Type =>
            return Null_Kind;
         when GNATCOLL.JSON.JSON_Boolean_Type =>
            return Boolean_Kind;
         when GNATCOLL.JSON.JSON_Int_Type =>
            return Integer_Kind;
         when GNATCOLL.JSON.JSON_Float_Type =>
            return Float_Kind;
         when GNATCOLL.JSON.JSON_String_Type =>
            return String_Kind;
         when GNATCOLL.JSON.JSON_Array_Type =>
            return Array_Kind;
         when GNATCOLL.JSON.JSON_Object_Type =>
            return Object_Kind;
      end case;
   end Kind;

   function Is_Null (Item : Value) return Boolean is
     (Kind (Item) = Null_Kind);

   function Has_Field (Item : Value; Name : String) return Boolean is
   begin
      if Kind (Item) /= Object_Kind then
         return False;
      end if;

      return GNATCOLL.JSON.Has_Field (Item.Data, Name);
   end Has_Field;

   function Field (Item : Value; Name : String) return Value is
   begin
      if Kind (Item) /= Object_Kind then
         raise Discord.Errors.Decode_Error with "JSON value is not an object";
      elsif not GNATCOLL.JSON.Has_Field (Item.Data, Name) then
         raise Discord.Errors.Decode_Error with
           "JSON object does not contain field '" & Name & "'";
      end if;

      return (Data => GNATCOLL.JSON.Get (Item.Data, Name));
   end Field;

   procedure Set_Field
     (Item : in out Value;
      Name : String;
      Data : Value)
   is
   begin
      if Kind (Item) /= Object_Kind then
         raise Discord.Errors.Encode_Error with "JSON value is not an object";
      end if;

      GNATCOLL.JSON.Set_Field (Item.Data, Name, Data.Data);
   end Set_Field;

   procedure Set_Field
     (Item : in out Value;
      Name : String;
      Data : String)
   is
   begin
      Set_Field (Item, Name, Create (Data));
   end Set_Field;

   procedure Set_Field
     (Item : in out Value;
      Name : String;
      Data : Boolean)
   is
   begin
      Set_Field (Item, Name, Create (Data));
   end Set_Field;

   procedure Set_Field
     (Item : in out Value;
      Name : String;
      Data : Integer)
   is
   begin
      Set_Field (Item, Name, Create (Data));
   end Set_Field;

   function Length (Item : Value) return Natural is
   begin
      if Kind (Item) /= Array_Kind then
         raise Discord.Errors.Decode_Error with "JSON value is not an array";
      end if;

      return GNATCOLL.JSON.Length (GNATCOLL.JSON.Get (Item.Data));
   end Length;

   function Element (Item : Value; Index : Positive) return Value is
   begin
      if Kind (Item) /= Array_Kind then
         raise Discord.Errors.Decode_Error with "JSON value is not an array";
      end if;

      return
        (Data =>
           GNATCOLL.JSON.Get (GNATCOLL.JSON.Get (Item.Data), Index));
   exception
      when Constraint_Error =>
         raise Discord.Errors.Decode_Error with
           "JSON array index is outside its bounds";
   end Element;

   procedure Append (Item : in out Value; Data : Value) is
   begin
      if Kind (Item) /= Array_Kind then
         raise Discord.Errors.Encode_Error with "JSON value is not an array";
      end if;

      GNATCOLL.JSON.Append (Item.Data, Data.Data);
   end Append;

   function As_String (Item : Value) return String is
   begin
      if Kind (Item) /= String_Kind then
         raise Discord.Errors.Decode_Error with "JSON value is not a string";
      end if;

      return GNATCOLL.JSON.Get (Item.Data);
   end As_String;

   function As_Boolean (Item : Value) return Boolean is
   begin
      if Kind (Item) /= Boolean_Kind then
         raise Discord.Errors.Decode_Error with "JSON value is not a boolean";
      end if;

      return GNATCOLL.JSON.Get (Item.Data);
   end As_Boolean;

   function As_Integer (Item : Value) return Integer is
   begin
      if Kind (Item) /= Integer_Kind then
         raise Discord.Errors.Decode_Error with "JSON value is not an integer";
      end if;

      return GNATCOLL.JSON.Get (Item.Data);
   exception
      when Constraint_Error =>
         raise Discord.Errors.Decode_Error with
           "JSON integer is outside the Ada Integer range";
   end As_Integer;

   function As_Long_Long_Integer (Item : Value) return Long_Long_Integer is
   begin
      if Kind (Item) /= Integer_Kind then
         raise Discord.Errors.Decode_Error with "JSON value is not an integer";
      end if;

      return GNATCOLL.JSON.Get (Item.Data);
   exception
      when Constraint_Error =>
         raise Discord.Errors.Decode_Error with
           "JSON integer is outside the Long_Long_Integer range";
   end As_Long_Long_Integer;

   function As_Long_Float (Item : Value) return Long_Float is
   begin
      if Kind (Item) = Integer_Kind then
         return Long_Float (As_Long_Long_Integer (Item));
      elsif Kind (Item) /= Float_Kind then
         raise Discord.Errors.Decode_Error with "JSON value is not a number";
      end if;

      return GNATCOLL.JSON.Get_Long_Float (Item.Data);
   end As_Long_Float;
end Discord.JSON;
