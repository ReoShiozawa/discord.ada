private with GNATCOLL.JSON;

package Discord.JSON is
   type Value_Kind is
     (Null_Kind,
      Boolean_Kind,
      Integer_Kind,
      Float_Kind,
      String_Kind,
      Array_Kind,
      Object_Kind);

   type Value is private;

   function Parse (Document : String) return Value;
   function Serialize (Item : Value; Compact : Boolean := True) return String;

   function Null_Value return Value;
   function Create (Item : Boolean) return Value;
   function Create (Item : Integer) return Value;
   function Create (Item : Long_Long_Integer) return Value;
   function Create (Item : Long_Float) return Value;
   function Create (Item : String) return Value;
   function Create_Object return Value;
   function Create_Array return Value;

   function Kind (Item : Value) return Value_Kind;
   function Is_Null (Item : Value) return Boolean;
   function Has_Field (Item : Value; Name : String) return Boolean;
   function Field (Item : Value; Name : String) return Value;
   procedure Set_Field
     (Item : in out Value;
      Name : String;
      Data : Value);
   procedure Set_Field
     (Item : in out Value;
      Name : String;
      Data : String);
   procedure Set_Field
     (Item : in out Value;
      Name : String;
      Data : Boolean);
   procedure Set_Field
     (Item : in out Value;
      Name : String;
      Data : Integer);

   function Length (Item : Value) return Natural;
   function Element (Item : Value; Index : Positive) return Value;
   procedure Append (Item : in out Value; Data : Value);

   function As_String (Item : Value) return String;
   function As_Boolean (Item : Value) return Boolean;
   function As_Integer (Item : Value) return Integer;
   function As_Long_Long_Integer (Item : Value) return Long_Long_Integer;
   function As_Long_Float (Item : Value) return Long_Float;

private
   type Value is record
      Data : GNATCOLL.JSON.JSON_Value := GNATCOLL.JSON.JSON_Null;
   end record;
end Discord.JSON;
