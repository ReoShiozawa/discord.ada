package body Discord.Gateway.Opcodes is
   function From_Integer (Value : Integer) return Opcode is
   begin
      case Value is
         when 0  => return Dispatch;
         when 1  => return Heartbeat;
         when 2  => return Identify;
         when 3  => return Presence_Update;
         when 4  => return Voice_State_Update;
         when 6  => return Resume;
         when 7  => return Reconnect;
         when 8  => return Request_Guild_Members;
         when 9  => return Invalid_Session;
         when 10 => return Hello;
         when 11 => return Heartbeat_ACK;
         when others => return Unknown;
      end case;
   end From_Integer;

   function To_Integer (Value : Opcode) return Integer is
   begin
      case Value is
         when Dispatch              => return 0;
         when Heartbeat             => return 1;
         when Identify              => return 2;
         when Presence_Update       => return 3;
         when Voice_State_Update    => return 4;
         when Resume                => return 6;
         when Reconnect             => return 7;
         when Request_Guild_Members => return 8;
         when Invalid_Session       => return 9;
         when Hello                 => return 10;
         when Heartbeat_ACK         => return 11;
         when Unknown               => return -1;
      end case;
   end To_Integer;
end Discord.Gateway.Opcodes;
