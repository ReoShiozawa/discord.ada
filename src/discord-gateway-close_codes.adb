package body Discord.Gateway.Close_Codes is
   function Action_For (Code : Natural) return Close_Action is
   begin
      case Code is
         when 4_004 | 4_010 | 4_011 | 4_012 | 4_013 | 4_014 =>
            return Stop;
         when 4_007 | 4_009 =>
            return Reconnect_And_Identify;
         when others =>
            return Reconnect_And_Resume;
      end case;
   end Action_For;

   function Description (Code : Natural) return String is
   begin
      case Code is
         when 1_000 => return "normal closure";
         when 4_000 => return "unknown error";
         when 4_001 => return "unknown opcode";
         when 4_002 => return "decode error";
         when 4_003 => return "not authenticated";
         when 4_004 => return "authentication failed";
         when 4_005 => return "already authenticated";
         when 4_007 => return "invalid sequence";
         when 4_008 => return "rate limited";
         when 4_009 => return "session timed out";
         when 4_010 => return "invalid shard";
         when 4_011 => return "sharding required";
         when 4_012 => return "invalid API version";
         when 4_013 => return "invalid intents";
         when 4_014 => return "disallowed intents";
         when others => return "WebSocket closed";
      end case;
   end Description;
end Discord.Gateway.Close_Codes;
