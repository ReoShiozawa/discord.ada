with Interfaces;

package Discord.Gateway.Intents is
   type Intent_Set is mod 2 ** 32;

   None : constant Intent_Set := 0;

   Guilds                    : constant Intent_Set := 2 ** 0;
   Guild_Members             : constant Intent_Set := 2 ** 1;
   Guild_Moderation          : constant Intent_Set := 2 ** 2;
   Guild_Expressions         : constant Intent_Set := 2 ** 3;
   Guild_Integrations        : constant Intent_Set := 2 ** 4;
   Guild_Webhooks            : constant Intent_Set := 2 ** 5;
   Guild_Invites             : constant Intent_Set := 2 ** 6;
   Guild_Voice_States        : constant Intent_Set := 2 ** 7;
   Guild_Presences           : constant Intent_Set := 2 ** 8;
   Guild_Messages            : constant Intent_Set := 2 ** 9;
   Guild_Message_Reactions   : constant Intent_Set := 2 ** 10;
   Guild_Message_Typing      : constant Intent_Set := 2 ** 11;
   Direct_Messages           : constant Intent_Set := 2 ** 12;
   Direct_Message_Reactions  : constant Intent_Set := 2 ** 13;
   Direct_Message_Typing     : constant Intent_Set := 2 ** 14;
   Message_Content           : constant Intent_Set := 2 ** 15;
   Guild_Scheduled_Events    : constant Intent_Set := 2 ** 16;
   Auto_Moderation_Config    : constant Intent_Set := 2 ** 20;
   Auto_Moderation_Execution : constant Intent_Set := 2 ** 21;
   Guild_Message_Polls       : constant Intent_Set := 2 ** 24;
   Direct_Message_Polls      : constant Intent_Set := 2 ** 25;

   Privileged : constant Intent_Set :=
     Guild_Members or Guild_Presences or Message_Content;

   function Contains (Set : Intent_Set; Intent : Intent_Set) return Boolean;
   function To_Unsigned_32 (Set : Intent_Set) return Interfaces.Unsigned_32;
end Discord.Gateway.Intents;
