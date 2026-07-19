with Discord.Errors;

package body Discord.Gateway.Payloads is
   use type Discord.JSON.Value_Kind;

   function Envelope
     (Op   : Discord.Gateway.Opcodes.Opcode;
      Data : Discord.JSON.Value)
      return Discord.JSON.Value
   is
      Result : Discord.JSON.Value := Discord.JSON.Create_Object;
   begin
      Discord.JSON.Set_Field
        (Result, "op", Discord.Gateway.Opcodes.To_Integer (Op));
      Discord.JSON.Set_Field (Result, "d", Data);
      return Result;
   end Envelope;

   function Decode (Document : String) return Payload is
      Root   : constant Discord.JSON.Value := Discord.JSON.Parse (Document);
      Result : Payload;
   begin
      if Discord.JSON.Kind (Root) /= Discord.JSON.Object_Kind
        or else not Discord.JSON.Has_Field (Root, "op")
        or else Discord.JSON.Kind (Discord.JSON.Field (Root, "op"))
          /= Discord.JSON.Integer_Kind
      then
         raise Discord.Errors.Decode_Error with
           "Gateway payload must contain an integer op field";
      end if;

      Result.Op := Discord.Gateway.Opcodes.From_Integer
        (Discord.JSON.As_Integer (Discord.JSON.Field (Root, "op")));

      if Discord.JSON.Has_Field (Root, "d") then
         Result.Data := Discord.JSON.Field (Root, "d");
      end if;

      if Discord.JSON.Has_Field (Root, "s")
        and then not Discord.JSON.Is_Null (Discord.JSON.Field (Root, "s"))
      then
         if Discord.JSON.Kind (Discord.JSON.Field (Root, "s"))
           /= Discord.JSON.Integer_Kind
         then
            raise Discord.Errors.Decode_Error with
              "Gateway payload s field must be an integer or null";
         end if;
         Result.Has_Sequence := True;
         Result.Sequence := Discord.JSON.As_Long_Long_Integer
           (Discord.JSON.Field (Root, "s"));
      end if;

      if Discord.JSON.Has_Field (Root, "t")
        and then not Discord.JSON.Is_Null (Discord.JSON.Field (Root, "t"))
      then
         if Discord.JSON.Kind (Discord.JSON.Field (Root, "t"))
           /= Discord.JSON.String_Kind
         then
            raise Discord.Errors.Decode_Error with
              "Gateway payload t field must be a string or null";
         end if;
         Result.Event_Name := Ada.Strings.Unbounded.To_Unbounded_String
           (Discord.JSON.As_String (Discord.JSON.Field (Root, "t")));
      end if;

      return Result;
   end Decode;

   function Heartbeat (Has_Sequence : Boolean; Sequence : Long_Long_Integer)
      return String
   is
      Data : constant Discord.JSON.Value :=
        (if Has_Sequence then Discord.JSON.Create (Sequence)
         else Discord.JSON.Null_Value);
   begin
      return Discord.JSON.Serialize
        (Envelope (Discord.Gateway.Opcodes.Heartbeat, Data));
   end Heartbeat;

   function Identify
     (Token   : String;
      Intents : Discord.Gateway.Intents.Intent_Set;
      OS      : String := "unknown";
      Library : String := "Discord_Ada")
      return String
   is
      Data       : Discord.JSON.Value := Discord.JSON.Create_Object;
      Properties : Discord.JSON.Value := Discord.JSON.Create_Object;
   begin
      Discord.JSON.Set_Field (Data, "token", Token);
      Discord.JSON.Set_Field
        (Data, "intents", Discord.JSON.Create (Long_Long_Integer (Intents)));
      Discord.JSON.Set_Field (Properties, "os", OS);
      Discord.JSON.Set_Field (Properties, "browser", Library);
      Discord.JSON.Set_Field (Properties, "device", Library);
      Discord.JSON.Set_Field (Data, "properties", Properties);
      return Discord.JSON.Serialize
        (Envelope (Discord.Gateway.Opcodes.Identify, Data));
   end Identify;

   function Resume
     (Token      : String;
      Session_Id : String;
      Sequence   : Long_Long_Integer)
      return String
   is
      Data : Discord.JSON.Value := Discord.JSON.Create_Object;
   begin
      Discord.JSON.Set_Field (Data, "token", Token);
      Discord.JSON.Set_Field (Data, "session_id", Session_Id);
      Discord.JSON.Set_Field
        (Data, "seq", Discord.JSON.Create (Sequence));
      return Discord.JSON.Serialize
        (Envelope (Discord.Gateway.Opcodes.Resume, Data));
   end Resume;
end Discord.Gateway.Payloads;
