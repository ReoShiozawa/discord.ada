with Discord.Models.Messages;

package Minimal_Bot_Handlers is
   procedure On_Message
     (Event_Name : String;
      Item       : Discord.Models.Messages.Message);
end Minimal_Bot_Handlers;
