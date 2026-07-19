package Discord.Gateway.Opcodes is
   type Opcode is
     (Dispatch,
      Heartbeat,
      Identify,
      Presence_Update,
      Voice_State_Update,
      Resume,
      Reconnect,
      Request_Guild_Members,
      Invalid_Session,
      Hello,
      Heartbeat_ACK,
      Unknown);

   function From_Integer (Value : Integer) return Opcode;
   function To_Integer (Value : Opcode) return Integer;
end Discord.Gateway.Opcodes;
