with Ada.Strings.Unbounded;
with Discord.Gateway.Intents;
with Discord.Gateway.Opcodes;
with Discord.JSON;

package Discord.Gateway.Payloads is
   type Payload is record
      Op           : Discord.Gateway.Opcodes.Opcode :=
        Discord.Gateway.Opcodes.Unknown;
      Data         : Discord.JSON.Value := Discord.JSON.Null_Value;
      Has_Sequence : Boolean := False;
      Sequence     : Long_Long_Integer := 0;
      Event_Name   : Ada.Strings.Unbounded.Unbounded_String;
   end record;

   function Decode (Document : String) return Payload;

   function Heartbeat (Has_Sequence : Boolean; Sequence : Long_Long_Integer)
      return String;

   function Identify
     (Token   : String;
      Intents : Discord.Gateway.Intents.Intent_Set;
      OS      : String := "unknown";
      Library : String := "Discord_Ada")
      return String;

   function Resume
     (Token      : String;
      Session_Id : String;
      Sequence   : Long_Long_Integer)
      return String;
end Discord.Gateway.Payloads;
